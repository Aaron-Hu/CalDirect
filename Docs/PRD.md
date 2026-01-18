# 项目代号：CalDirect (v1.0.0)

**目标：** 构建一个基于 iCalendar (RFC 5545) 协议的动态日程分发应用。
**产品愿景：** 建立一个连接实体（KOL/商家/赛事）与用户手机日历的桥梁，实现无干扰、高触达的信息分发

1. 核心商业方案 (Business Strategy)
产品定义：专为 KOL 打造的日程分发工具。粉丝无需下载 App，通过一个链接即可将 KOL 行程植入系统日历。
核心痛点解决：
触达率：避开社交媒体算法，利用系统日历的“强制置顶”和“定时提醒”。
掌控权：KOL 注销账户后，分发出去的所有链接瞬间物理失效，彻底保护隐私。
收款路径：
主渠道：iOS 应用内购买 (Apple IAP)。年收入 $1M 以下申请“小型企业计划”，抽佣 15%。
管理工具：RevenueCat。免去自建支付校验后端的痛苦，月收入 $2,500 以下免费。
2. 系统架构设计 (Technical Architecture)
采用 前后端分离 + 边缘计算 的现代架构，确保全球低延迟且无需维护物理服务器。
层次    技术选型    功能描述
iOS 客户端    Swift / SwiftUI    KOL 使用，负责日程管理、Apple 登录、内购支付
数据存储层    Supabase (PostgreSQL)    存储用户信息与日程数据。建议选 香港节点 兼顾内外访问
边缘计算层    Cloudflare Workers    整个系统的“大脑”。负责生成 .ics 文件、渲染 H5 落地页
状态缓存层    Cloudflare KV    存储 KOL_ID: status 键值对，用于在边缘侧毫秒级判断链接效力
内购中台    RevenueCat    处理苹果支付收据校验，通过 Webhook 同步权限至 Supabase
3. 核心功能实现细节
3.1 链接“注销即失效”逻辑
用户操作：KOL 在 App 点击“注销账号”。
数据层：iOS App 调用 Supabase API 删除记录。
边缘同步：Supabase 触发 Edge Function，调用 Cloudflare API 删除 KV 里的 active 状态。
强制刷新：同步调用 Cloudflare Purge Cache API，清除该 KOL 对应的 .ics 和 H5 页面缓存。
最终效果：全球任何角落的粉丝再次访问时，Cloudflare Worker 发现缓存已空且 KV 状态失效，直接返回 410 Gone。
3.2 边缘生成 .ics 日历文件
在 Cloudflare Worker 中通过 TypeScript 拼接字符串，而非运行笨重的库：
格式：遵循 iCalendar 标准（BEGIN:VCALENDAR...）。
优化：在 Header 中加入 X-WR-CALNAME 设置日历名，加入 REFRESH-INTERVAL 建议手机更新频率。
响应头：设置 Content-Type: text/calendar。
3.3 缓存与性能优化
由于手机日历会定期（如每小时）自动刷新，必须防止流量穿透到数据库：
边缘缓存：在 Worker 中设置 Cache-Control: public, max-age=3600。
条件请求：利用 ETag (内容哈希值)。如果日程没变，Worker 返回 304 Not Modified，不消耗流量。
4. 开发指南 (Development Guide)
4.1 iOS 端开发
认证：集成 Sign in with Apple。这是 2026 年个人出海/国内 App 的唯一最优解（无需短信费，国内外通用）。
数据操作：使用 supabase-swift SDK。
读取：supabase.database.from("schedules").select()...
安全：必须开启 Row Level Security (RLS)，确保 KOL 只能读写自己的日程。
4.2 后端逻辑 (TypeScript)
Cloudflare Worker：作为网关，处理 ://caldirect.com[KOL_ID] 的所有流量。
H5 落地页：在 Worker 中直接返回一段带有 Tailwind CSS 的 HTML，用于粉丝在浏览器预览日程。
5. 关键风控与避坑 (Anti-Fraud)
跳过人机验证：Cloudflare 默认的“Let us know you are human”会阻挡手机日历的自动同步。
对策：在 Cloudflare WAF 中针对 .ics 路径配置 “Skip” 规则，放行已知的日历 User-Agent（如 iOS/17.x dataaccessd）。
保活机制：Supabase 免费项目 1 周不活动会休眠。
对策：使用 GitHub Actions 每 3 天自动发一个 API 请求，实现零成本永久在线。
6. 运营成本与收益分析 (2026版)
6.1 成本清单 (起步期)
固定成本：Apple 开发者账号 ($99/年) + 域名 ($15/年) ≈ 810 RMB/年。
变动成本：
Supabase/Cloudflare/RevenueCat：利用免费额度，前期均为 0元。
苹果佣金：收入的 15%。
服务器压力：由于 Cloudflare 挡在前面，粉丝再多也不会导致带宽费飙升。
6.2 营销建议
冷启动：私信垂直博主（球鞋发售、考公、考研），赠送永久会员。
社交裂变：在 H5 落地页放置“Powered by CalDirect”链接，通过博主的分发链接被动获客。
7. 总结建议
CalDirect 方案是一个典型的 “厚前端、薄后端、强边缘” 架构。
后端：不要自己写，全部托管给 Supabase。
支付：不要自己接，全部交给 RevenueCat + IAP。
分发：不要用服务器传，全部交给 Cloudflare Workers。
