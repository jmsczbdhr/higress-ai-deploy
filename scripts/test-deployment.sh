#!/bin/bash
set -e

# 测试 Higress AI 网关部署是否成功

BLUE='\033[0;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

info() {
    echo -e "${BLUE}[TEST] $*${NC}"
}

success() {
    echo -e "${GREEN}[PASS] $*${NC}"
}

fail() {
    echo -e "${RED}[FAIL] $*${NC}"
    exit 1
}

info "检查 Higress 部署状态..."

# 检查命名空间存在
if ! kubectl get namespace higress-system &> /dev/null; then
    fail "命名空间 higress-system 不存在"
fi
success "✓ 命名空间存在"

# 检查 Pod 运行
PODS=$(kubectl get pods -n higress-system -l app.kubernetes.io/name=higress --field-selector status.phase=Running | grep -v NAME | wc -l)
if [ "$PODS" -eq "0" ]; then
    fail "没有运行中的 Higress Pod"
fi
success "✓ 有 $PODS 个运行中的 Pod"

# 检查 AI Gateway 服务
if ! kubectl get service ai-gateway -n higress-system &> /dev/null; then
    info "AI Gateway service 未找到，可能需要先应用配置"
else
    success "✓ AI Gateway service 存在"
fi

# 显示所有资源
echo ""
info "当前 Higress 系统资源状态:"
kubectl get all -n higress-system

echo ""
success "✅ 基本部署检查通过！"
echo ""
info "下一步:"
echo "1. 配置 API Key 到 examples/*.yaml"
echo "2. 执行 kubectl apply -f examples/openai-proxy.yaml"
echo "3. 使用 kubectl port-forward svc/higress-gateway 8080:80 -n higress-system"
echo "4. 测试 API 调用"
