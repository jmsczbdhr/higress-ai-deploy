#!/bin/bash
# 帮助脚本：将 API Key 转换为 base64 编码，方便填入 Secret 配置

if [ $# -ne 1 ]; then
    echo "用法: ./encode-key.sh <your-api-key>"
    echo "示例: ./encode-key.sh sk-abc123xyz"
    exit 1
fi

echo -n "$1" | base64
