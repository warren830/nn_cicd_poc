# Nginx Hello World on AWS China

这个项目使用Terraform在AWS中国区域部署一个运行nginx的EC2实例，通过端口10999提供"Hello World"服务。

## 架构

- **EC2实例**: t3.small
- **操作系统**: Amazon Linux 2
- **Web服务器**: Nginx
- **端口**: 10999
- **区域**: cn-north-1 (AWS中国北京)

## 本地部署

### 前置条件

1. 安装Terraform
2. 配置AWS CLI profile `ychchen-china`
3. 确保有AWS中国区域的访问权限

### 部署步骤

```bash
# 初始化Terraform
terraform init

# 查看执行计划
terraform plan

# 部署基础设施
terraform apply
```

部署完成后，访问输出的URL即可看到"Hello World"页面。

## CI/CD

项目使用Azure DevOps进行持续集成和部署：

1. 代码推送到main分支触发pipeline
2. 自动执行terraform plan
3. 在production环境中自动部署

### Azure DevOps设置

1. 创建AWS服务连接，命名为`AWS-China-Connection`
2. 配置AWS中国区域的访问凭证
3. 创建production环境用于部署审批

## 清理资源

```bash
terraform destroy
```
