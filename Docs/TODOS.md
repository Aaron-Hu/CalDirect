# CalDirect 开发待办事项

## 1. 配置文件设置

### 1.1 Supabase 配置
**文件**: `CalDirect2/Models/Config.swift`

填入 Supabase 凭证：
```swift
static let supabaseURL = URL(string: "YOUR_SUPABASE_URL")!
static let supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY"
```

**获取方式**:
1. 登录 [Supabase Console](https://supabase.com/dashboard)
2. 创建新项目
3. 在 Settings > API 中获取 URL 和 anon key

### 1.2 RevenueCat 配置
**文件**: `CalDirect2/Models/Config.swift`

填入 RevenueCat API Key：
```swift
static let revenueCatAPIKey = "YOUR_REVENUECAT_API_KEY"
```

**获取方式**:
1. 登录 [RevenueCat Dashboard](https://app.revenuecat.com/)
2. 创建新项目
3. 在 API Keys 中获取公钥

---

## 2. Supabase 数据库设置

### 2.1 创建数据库表
在 Supabase SQL Editor 中执行以下 SQL：

```sql
-- profiles 表 (用户资料)
CREATE TABLE profiles (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  apple_id TEXT UNIQUE NOT NULL,
  email TEXT,
  display_name TEXT,
  subscription_tier TEXT DEFAULT 'free',
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- schedules 表 (日程)
CREATE TABLE schedules (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT,
  location TEXT,
  start_date TIMESTAMP WITH TIME ZONE NOT NULL,
  end_date TIMESTAMP WITH TIME ZONE NOT NULL,
  is_all_day BOOLEAN DEFAULT false,
  recurrence_rule TEXT,
  url TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 创建索引
CREATE INDEX idx_schedules_user_id ON schedules(user_id);
CREATE INDEX idx_schedules_start_date ON schedules(start_date);
CREATE INDEX idx_profiles_apple_id ON profiles(apple_id);
```

### 2.2 启用行级安全 (RLS)
```sql
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE schedules ENABLE ROW LEVEL SECURITY;
```

### 2.3 创建 RLS 策略
```sql
-- profiles 策略
CREATE POLICY "Users can view own profile" ON profiles
  FOR SELECT USING (auth.uid()::text = apple_id);

CREATE POLICY "Users can insert own profile" ON profiles
  FOR INSERT WITH CHECK (auth.uid()::text = apple_id);

CREATE POLICY "Users can update own profile" ON profiles
  FOR UPDATE USING (auth.uid()::text = apple_id);

CREATE POLICY "Users can delete own profile" ON profiles
  FOR DELETE USING (auth.uid()::text = apple_id);

-- schedules 策略
CREATE POLICY "Users can view own schedules" ON schedules
  FOR SELECT USING (user_id IN (SELECT id FROM profiles WHERE apple_id = auth.uid()::text));

CREATE POLICY "Users can insert own schedules" ON schedules
  FOR INSERT WITH CHECK (user_id IN (SELECT id FROM profiles WHERE apple_id = auth.uid()::text));

CREATE POLICY "Users can update own schedules" ON schedules
  FOR UPDATE USING (user_id IN (SELECT id FROM profiles WHERE apple_id = auth.uid()::text));

CREATE POLICY "Users can delete own schedules" ON schedules
  FOR DELETE USING (user_id IN (SELECT id FROM profiles WHERE apple_id = auth.uid()::text));
```

---

## 3. Sign in with Apple 配置

### 3.1 Apple Developer 配置
1. 登录 [Apple Developer](https://developer.apple.com/)
2. 创建 App ID，勾选 "Sign In with Apple"
3. 在 Xcode 中添加 Capability: "Sign In with Apple"

### 3.2 Supabase Auth 配置
1. 在 Supabase Dashboard > Authentication > Providers
2. 启用 "Apple" provider
3. 填入 Apple Client ID

---

## 4. RevenueCat 配置

### 4.1 创建产品
在 RevenueCat Dashboard > Products 中创建：

| Product ID | 名称 | 类型 |
|-----------|------|------|
| `com.caldirect.premium.monthly` | 月度会员 | Monthly Subscription |
| `com.caldirect.premium.yearly` | 年度会员 | Annual Subscription |
| `com.caldirect.lifetime` | 终身会员 | Non-consumable |

### 4.2 配置 Entitlements
在 RevenueCat Dashboard > Entitlements 中创建：
- **entitlement_id**: `premium`
- **product_ids**: 关联上述所有产品

### 4.3 App Store Connect 配置
1. 创建上述产品在 App Store Connect
2. 设置价格和订阅说明
3. 提交审核

---

## 5. Cloudflare Workers 配置

### 5.1 创建 Worker
参考 PRD 中的 Cloudflare Workers 配置：

```typescript
// 处理 .ics 文件生成
export default {
  async fetch(request) {
    const url = new URL(request.url);
    const kolId = url.pathname.split('/')[1];

    // 检查 KV 状态
    const isActive = await env.KV.get(`kol_${kolId}`);
    if (!isActive) return new Response('410 Gone', { status: 410 });

    // 从 Supabase 获取日程
    const schedules = await fetchSchedules(kolId);

    // 生成 .ics 文件
    const ics = generateICS(schedules);

    return new Response(ics, {
      headers: {
        'Content-Type': 'text/calendar',
        'Cache-Control': 'public, max-age=3600',
      },
    });
  }
};
```

### 5.2 WAF 配置
跳过 .ics 路径的人机验证：
- 在 Cloudflare WAF 中配置规则
- 跳径匹配: `*.ics`
- User-Agent: `*iOS/* dataaccessd*`
- Action: Skip

---

## 6. 测试清单

- [ ] Sign in with Apple 登录流程
- [ ] 日程 CRUD 操作
- [ ] 订阅购买流程 (Sandbox 测试)
- [ ] 恢复购买功能
- [ ] 退出登录
- [ ] 删除账号
- [ ] 日历链接订阅测试

---

## 7. 上架前准备

- [ ] 创建 App Store Connect 应用
- [ ] 配置隐私政策 URL
- [ ] 准备应用截图
- [ ] 编写应用描述
- [ ] 设置价格和销售地区
- [ ] 提交审核
