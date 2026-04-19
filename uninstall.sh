#!/bin/bash
set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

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
        error "$1 未安装"
    fi
}

check_dependency kubectl
check_dependency helm

info "开始卸载 Higress AI 网关..."

# 卸载 Helm
if helm list -n higress-system | grep -q "higress"; then
    helm uninstall higress -n higress-system
    success "✓ Helm 发布已删除"
else
    warn "Higress 未通过 Helm 安装"
fi

# 删除 CRDs
info "清理 AI 网关自定义资源..."
kubectl delete -f https://github.com/higress-group/higress-ui/releases/download/crd/ai-higress-io_v1alpha1_aimodel.yaml 2>/dev/null || true
kubectl delete -f https://github.com/higress-group/higress-ui/releases/download/crd/ai-higress-io_v1alpha1_aiprovider.yaml 2>/dev/null || true
kubectl delete -f https://github.com/higress-group/higress-ui/releases/download/crd/ai-higress-io_v1alpha1_airoute.yaml 2>/dev/null || true
success "✓ 自定义资源已清理"

# 删除命名空间
read -p "是否删除 higress-system 命名空间？(y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    kubectl delete namespace higress-system
    success "✓ 命名空间已删除"
else
    info "命名空间保留"
fi

success "🎉 Higress AI 网关卸载完成！"
