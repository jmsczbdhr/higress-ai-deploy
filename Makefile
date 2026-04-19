.PHONY: deploy uninstall test package-offline deploy-offline help

help:
	@echo "Higress AI 网关部署工具"
	@echo ""
	@echo "可用命令:"
	@echo "  make deploy        - 在线部署到 Kubernetes"
	@echo "  make uninstall     - 卸载 Higress AI 网关"
	@echo "  make test          - 测试部署状态"
	@echo "  make package-offline - 在有网环境打包用于离线部署"
	@echo "  make deploy-offline - 在孤岛环境离线部署"
	@echo "  make help          - 显示此帮助"

deploy:
	chmod +x deploy.sh && ./deploy.sh

uninstall:
	chmod +x uninstall.sh && ./uninstall.sh

test:
	chmod +x scripts/test-deployment.sh && ./scripts/test-deployment.sh

package-offline:
	chmod +x package-offline.sh && ./package-offline.sh

deploy-offline:
	chmod +x deploy-offline.sh && ./deploy-offline.sh
