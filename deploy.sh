#!/bin/bash
set -e

# Higress AI 网关一键部署脚本
# 兼容性：支持 bash 3.2+，运行于 Linux/macOS/WSL2

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

info() {
    echo -e "${BLUE}[INFO] $*${NC}"
}

success() {
    echo -e "${GREEN}[SUCCESS] $*${NC}"
}

warn() {
    echo -e "${YELLOW}[WARN] $*${NC}"
}

error() {
    echo -e "${RED}[ERROR] $*${NC}"
    exit 1
}

# 检查依赖
check_dependency() {
    if ! command -v $1 &> /dev/null; then
        error "$1 未安装，请先安装 $1 后再继续"
    fi
}

info "检查依赖..."
check_dependency kubectl
check_dependency helm
info "✓ 依赖检查通过"

# 检查集群连接
info "检查 Kubernetes 集群连接..."
if ! kubectl cluster-info &> /dev/null; then
    error "无法连接到 Kubernetes 集群，请检查 kubeconfig 配置"
fi
success "✓ 集群连接正常"

# 添加 Helm 仓库
info "添加 Higress Helm 仓库..."
helm repo add higress.io https://higress.io/helm-charts || true
helm repo update
success "✓ Helm 仓库已更新"

# 创建命名空间
info "创建命名空间 higress-system..."
kubectl create namespace higress-system 2>/dev/null || true
success "✓ 命名空间已准备"

# 检查是否已安装
if helm list -n higress-system | grep -q "higress"; then
    warn "Higress 已安装，将进行升级..."
    helm upgrade higress higress.io/higress \
        --namespace higress-system \
        --values values-ai.yaml \
        --wait
else
    info "安装 Higress AI 网关..."
    helm install higress higress.io/higress \
        --create-namespace \
        --namespace higress-system \
        --values values-ai.yaml \
        --wait
fi

success "✓ Higress 安装/升级完成"

# 显示状态
info "当前部署状态："
kubectl get pods -n higress-system

echo ""
info "下一步："
echo "1. 配置 AI 上游服务：kubectl apply -f examples/openai-proxy.yaml"
echo "2. 端口转发测试：kubectl port-forward svc/higress-gateway 8080:80 -n higress-system"
echo "3. 测试 API：curl http://localhost:8080/v1/chat/completions -H 'Content-Type: application/json' -d '{\"model\":\"gpt-3.5-turbo\",\"messages\":[{\"role\":\"user\",\"content\":\"你好\"}]}'"
echo ""
success "🎉 Higress AI 网关部署完成！"
