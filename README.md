# Higress AI 网关部署工具

本工具用于快速部署 Higress AI 网关到 Kubernetes 集群，支持一键部署和配置。

## 什么是 Higress AI 网关

Higress AI 网关是基于 Higress 构建的 AI 网关，提供以下能力：
- **统一协议入口**：统一接入 OpenAI、Anthropic、Gemini、通义千问、文心一言、豆包等主流大模型 API
- **协议转换**：内部服务使用 OpenAI 协议，可转发到任意后端厂商，无需修改代码切换模型
- **负载均衡**：多 key 轮询，解决单 key 限流问题
- **故障转移**：自动重试兜底，提升可用性
- **Token 限流**：基于 Token 的速率限制，更贴合 AI 场景
- **Token 统计**：实时统计各个模型的 Token 使用量
- **密钥安全**：后端 API Key 不在前端暴露，防止密钥泄露

## 快速开始

### 前置要求
- Kubernetes 1.20+ 集群
- `kubectl` 已配置访问集群
- `helm` v3 已安装

### 方式一：本地 Docker Compose（推荐用于测试）

无需 Kubernetes，直接使用 Docker 在本地运行：

**在线环境直接运行：**
```bash
# 复制环境变量示例
cp docker-local/.env.example docker-local/.env
# 编辑 .env 文件，填入你的 Anthropic API Key

# 启动
docker-compose up -d
```

**孤岛环境离线运行：**
在有网机器上打包：
```bash
./package-docker-offline.sh
# 输出: higress-ai-docker-offline-YYYYMMDD.tar.gz
```

传输到离线环境后部署：
```bash
tar -xzf higress-ai-docker-offline-YYYYMMDD.tar.gz
for img in *.tar; do docker load -i $img; done
cp docker-local/.env.example docker-local/.env
# 编辑 .env 填入 API Key
docker-compose up -d
```

网关会在 `http://localhost:8080` 启动，然后就可以在 ClaudeCode 中配置 `http://localhost:8080/v1` 作为自定义端点。

### 方式二：Kubernetes 一键部署

```bash
# 克隆本仓库
git clone https://github.com/your-org/higress-ai-deploy.git
cd higress-ai-deploy

# 执行部署脚本
chmod +x deploy.sh
./deploy.sh
```

### 方式三：孤岛/离线环境部署

对于没有外网连接的孤岛环境，可以在有网环境打包后传到离线环境部署：

**步骤 1：在有网络的机器上打包**

```bash
git clone https://github.com/your-org/higress-ai-deploy.git
cd higress-ai-deploy
make package-offline
# 输出: higress-ai-offline-YYYYMMDD.tar.gz
```

这一步会自动：
- 拉取所有需要的 Docker 镜像
- 下载 Higress Helm Chart
- 将所有内容打包成一个压缩文件

**步骤 2：传输到离线环境并部署**

将 `higress-ai-offline-YYYYMMDD.tar.gz` 传到目标孤岛环境：

```bash
# 解压
tar -xzf higress-ai-offline-YYYYMMDD.tar.gz

# 执行离线部署
make deploy-offline
# 或者: ./deploy-offline.sh
```

部署脚本会自动：
- 加载所有 Docker 镜像到本地 Docker
- 使用本地 Helm Chart 安装
- 不需要访问任何外网

### 手动部署 (Kubernetes)

1. 添加 Helm 仓库
```bash
helm repo add higress.io https://higress.io/helm-charts
helm repo update
```

2. 安装 Higress
```bash
helm install higress higress.io/higress \
  --create-namespace \
  --namespace higress-system \
  --values values-ai.yaml
```

3. 配置 AI 上游服务和路由
```bash
kubectl apply -f examples/openai-proxy.yaml
```

4. 测试访问
```bash
# 端口转发
kubectl port-forward svc/higress-gateway 8080:80 -n higress-system

# 测试调用
curl http://localhost:8080/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "gpt-3.5-turbo",
    "messages": [
      {
        "role": "user",
        "content": "你好"
      }
    ]
  }'
```

## 配置示例

### 配置 ClaudeCode 兼容（推荐）

Higress AI 网关可以配置为 ClaudeCode 桌面客户端兼容，让 ClaudeCode 使用你自己的 Anthropic API Key 或其他模型。

1. 对你的 API Key 进行 base64 编码：
```bash
./scripts/encode-key.sh sk-ant-xxx-your-anthropic-key
```

2. 编辑 `examples/claude-code-compatible.yaml`，替换 `apiKey` 为编码后的值：

3. 应用配置：
```bash
kubectl apply -f examples/claude-code-compatible.yaml
```

4. 在 ClaudeCode 中配置自定义端点：
   - 设置 → 开发者 → 自定义 OpenAI 兼容端点
   - Base URL: `http://localhost:8080/v1`
   - API Key: 任意值（因为密钥存储在网关）

详情参见 [ClaudeCode 配置说明](#claudecode-配置)。

### 配置 OpenAI 代理

编辑 `examples/openai-proxy.yaml`，替换 `openai-api-key` 为你的 OpenAI API Key，然后应用：

```bash
kubectl apply -f examples/openai-proxy.yaml
```

### 配置多个大模型

查看 `examples/multi-model.yaml` 示例，可以同时配置多个模型提供商。

## 卸载

```bash
./uninstall.sh
```

或者手动卸载：

```bash
helm uninstall higress -n higress-system
kubectl delete namespace higress-system
```

## 架构图

```
┌─────────────┐      ┌─────────────────┐      ┌─────────────────┐
│   Client    │ ────▶ │  Higress AI     │ ────▶ │  OpenAI API     │
│   应用      │      │    网关          │      │                 │
└─────────────┘      └─────────────────┘      └─────────────────┘
                          │
                          ├─▶ │  Anthropic API  │
                          ├─▶ │  Gemini API     │
                          ├─▶ │  通义千问 API   │
                          └─▶ │  文心一言 API   │
```

## 特性说明

| 特性 | 说明 |
|------|------|
| 协议转换 | 支持 OpenAI 协议转其他厂商协议 |
| 多 Key 轮询 | 多个 API Key 自动负载均衡 |
| 故障转移 | 失败自动重试切换到可用 Key |
| Token 限流 | 按 Token 数量进行速率限制 |
| Token 统计 | 统计 Token 使用量 |
| 密钥保护 | API Key 存储在网关，不暴露给客户端 |
| 流式响应 | 支持 SSE 流式响应转发 |

## 监控

部署完成后可通过以下地址访问监控：

```bash
kubectl port-forward svc/higress-controller 8081:80 -n higress-system
```
访问 http://localhost:8081 查看控制台。

## ClaudeCode 配置

Higress AI 网关天然兼容 ClaudeCode 的"自定义 OpenAI 兼容端点"功能。这意味着：

-  ClaudeCode → Higress AI 网关 → Anthropic API / OpenAI API / 其他模型
-  API Key 安全保存在 Kubernetes 集群中，不会泄露给 ClaudeCode 客户端
-  可以在 ClaudeCode 中使用多个不同的模型提供商

### 配置步骤

1. **部署 Higress AI 网关**
```bash
./deploy.sh
```

2. **配置 Anthropic 提供商**
```bash
# 编码你的 Anthropic API Key
./scripts/encode-key.sh sk-ant-xxxxxxx

# 复制输出，粘贴到 examples/claude-code-compatible.yaml 中的 apiKey 字段
vim examples/claude-code-compatible.yaml

# 应用配置
kubectl apply -f examples/claude-code-compatible.yaml
```

3. **端口转发**（本地测试）
```bash
kubectl port-forward svc/higress-gateway 8080:80 -n higress-system
```

4. **在 ClaudeCode 中配置**

打开 ClaudeCode 设置:
- `文件` → `设置` → `开发者`
- 勾选 `启用自定义 OpenAI 兼容端点`
- `Base URL` 填写: `http://localhost:8080/v1`
- `API Key` 填写任意字符串（例如 `xxx`），因为实际密钥由网关保管
- 保存设置

5. **开始使用**

现在 ClaudeCode 会通过你的 Higress AI 网关调用 Anthropic API，API Key 不会暴露给客户端。

### 使用其他模型

你可以在 Higress 中配置多个模型，ClaudeCode 仍然使用 OpenAI 兼容协议访问：

| ClaudeCode 中模型名 | 实际后端 | 说明 |
|-------------------|---------|------|
| claude-3-5-sonnet | Anthropic | 原生 Claude 模型 |
| claude-3-opus | Anthropic | 原生 Claude 模型 |
| gpt-4o | OpenAI | OpenAI GPT-4 |
| qwen-max | 通义千问 | 阿里云通义千问（需额外配置） |

Higress 会根据模型名自动路由到正确的提供商。

## 支持的模型提供商

| 厂商 | 类型 | 支持 |
|------|------|------|
| OpenAI | openai | ✅ |
| Anthropic | anthropic | ✅ |
| Google Gemini | gemini | ✅ |
| 阿里云通义千问 | dashscope | ✅ |
| 百度文心一言 | ernie | ✅ |
| 字节豆包 | doubao | ✅ |
| OpenAI 兼容接口 | openai-compat | ✅ |
