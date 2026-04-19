#!/bin/bash
set -e

# Higress AI 网关离线打包脚本
# 在有网络环境运行此脚本，下载所有需要的 Docker 镜像和 Helm Chart
# 打包后的压缩文件可以传到孤岛环境进行离线部署

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info() {
    echo -e "${BLUE}[PACKAGE] $*${NC}"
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
check_dependency tar

# 创建工作目录
OUTPUT_DIR="./offline-pack"
mkdir -p $OUTPUT_DIR/charts
mkdir -p $OUTPUT_DIR/images

# 需要拉取的镜像列表
IMAGES=(
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/ai-gateway:latest"
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/controller:latest"
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/gateway:latest"
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/console:latest"
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/pilot:latest"
    "higressio/istio-proxyv2:1.20.0-higress.0"
)

info "开始拉取 Docker 镜像..."
for img in "${IMAGES[@]}"; do
    info "拉取镜像: $img"
    docker pull "$img"

    # 保存为 tar 文件
    img_tar=$(echo "$img" | tr '/' '_' | tr ':' '_').tar
    docker save -o "$OUTPUT_DIR/images/$img_tar" "$img"
    success "✓ 已保存: $img_tar"
done

# 下载 Helm chart
info "下载 Higress Helm Chart..."
helm repo add higress.io https://higress.io/helm-charts
helm repo update
helm pull higress.io/higress --untar --untardir "$OUTPUT_DIR/charts"

# 复制 values 文件
cp values-ai.yaml "$OUTPUT_DIR/"

# 复制部署脚本
cp deploy-offline.sh "$OUTPUT_DIR/"
cp examples/claude-code-compatible.yaml "$OUTPUT_DIR/"
cp examples/*.yaml "$OUTPUT_DIR/"

# 创建版本信息
cat > "$OUTPUT_DIR/version.txt" <<EOF
Higress AI Gateway Offline Package
Build date: $(date)
Images:
$(for img in "${IMAGES[@]}"; do echo "  - $img"; done)
EOF

# 打包
info "创建压缩包..."
PACKAGE_NAME="higress-ai-offline-$(date +%Y%m%d).tar.gz"
tar -czf "$PACKAGE_NAME" -C "$OUTPUT_DIR" .

success "✓ 离线打包完成: $PACKAGE_NAME"
info "文件大小: $(du -h $PACKAGE_NAME | cut -f1)"
echo ""
info "下一步：将 $PACKAGE_NAME 传输到目标孤岛环境，然后解压执行:"
echo "  tar -xzf $PACKAGE_NAME"
echo "  ./deploy-offline.sh"
echo ""
