#!/bin/bash
# 清理离线打包产生的临时文件

set -e

echo "清理离线打包临时文件..."
rm -rf ./offline-pack
echo "✓ 已清理"
