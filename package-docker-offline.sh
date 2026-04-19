#!/bin/bash
set -e

# 本地 Docker Compose 离线打包脚本
# 在有网环境拉取镜像并打包，用于在孤岛环境本地运行

BLUE='\033[0;34m'
GREEN='\033[0;32m'
NC='\033[0m'

info() {
    echo -e "${BLUE}[PACKAGE] $*${NC}"
}

success() {
    echo -e "${GREEN}[SUCCESS] $*${NC}"
}

# 需要拉取的镜像
IMAGES=(
    "higress-registry.cn-hangzhou.cr.aliyuncs.com/higress/higress-local:latest"
)

OUTPUT_DIR="./offline-docker"
mkdir -p $OUTPUT_DIR

info "拉取 Docker 镜像..."
for img in "${IMAGES[@]}"; do
    docker pull "$img"
    img_tar=$(echo "$img" | tr '/' '_' | tr ':' '_').tar
    docker save -o "$OUTPUT_DIR/$img_tar" "$img"
    success "已保存: $img_tar"
done

# 复制配置文件
cp docker-compose.yml $OUTPUT_DIR/
cp -r docker-local $OUTPUT_DIR/

# 打包
PACKAGE_NAME="higress-ai-docker-offline-$(date +%Y%m%d).tar.gz"
tar -czf "$PACKAGE_NAME" -C "$OUTPUT_DIR" .

success "打包完成: $PACKAGE_NAME"
echo ""
echo "在离线环境："
echo "  tar -xzf $PACKAGE_NAME"
echo "  docker load -i images/*.tar"
echo "  cp docker-local/.env.example docker-local/.env"
echo "  # 编辑 .env 填入 API Key"
echo "  docker-compose up -d"
