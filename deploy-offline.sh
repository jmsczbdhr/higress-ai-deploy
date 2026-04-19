#!/bin/bash
set -e

# Higress AI 网关离线部署脚本
# 在孤岛环境运行此脚本，加载已打包的 Docker 镜像并部署

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info() {
    echo -e "${BLUE}[OFFLINE-DEPLOY] $*${NC}"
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
check_dependency docker
check_dependency helm
check_dependency kubectl
check_dependency tar
info "✓ 依赖检查通过"

# 检查集群连接
info "检查 Kubernetes 集群连接..."
if ! kubectl cluster-info &> /dev/null; then
    error "无法连接到 Kubernetes 集群，请检查 kubeconfig 配置"
fi
success "✓ 集群连接正常"

# 加载 Docker 镜像
info "开始加载 Docker 镜像..."
IMAGE_DIR="./images"
for img_tar in "$IMAGE_DIR"/*.tar; do
    if [ -f "$img_tar" ]; then
        info "加载镜像: $(basename $img_tar)"
        docker load -i "$img_tar"
        success "✓ 已加载: $(basename $img_tar)"
    fi
done

# 检查 charts 目录
CHART_DIR="./charts/higress"
if [ ! -d "$CHART_DIR" ]; then
    error "未找到 Helm Chart 目录: $CHART_DIR"
fi

# 创建命名空间
info "创建命名空间 higress-system..."
kubectl create namespace higress-system 2>/dev/null || true
success "✓ 命名空间已准备"

# 检查是否已安装
if helm list -n higress-system | grep -q "higress"; then
    warn "Higress 已安装，将进行升级..."
    helm upgrade higress "$CHART_DIR" \
        --namespace higress-system \
        --values values-ai.yaml \
        --wait
else
    info "安装 Higress AI 网关..."
    helm install higress "$CHART_DIR" \
        --create-namespace \
        --namespace higress-system \
        --values values-ai.yaml \
        --wait
fi

success "✓ Higress 离线安装完成"

# 显示状态
info "当前部署状态："
kubectl get pods -n higress-system

echo ""
info "下一步："
echo "1. 配置 AI 上游服务：kubectl apply -f claude-code-compatible.yaml"
echo "2. 端口转发测试：kubectl port-forward svc/higress-gateway 8080:80 -n higress-system"
echo "3. 在 ClaudeCode 配置：Base URL = http://localhost:8080/v1"
echo ""
success "🎉 Higress AI 网关离线部署完成！"
