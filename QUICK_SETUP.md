# Azure DevOps 快速设置指南

## 5分钟快速设置

### 1. 创建AWS IAM用户（2分钟）

```bash
# 创建用户
aws iam create-user --user-name azure-devops-terraform --profile ychchen-china

# 创建访问密钥（保存输出的AccessKeyId和SecretAccessKey）
aws iam create-access-key --user-name azure-devops-terraform --profile ychchen-china

# 附加管理员权限（生产环境请使用最小权限）
aws iam attach-user-policy --user-name azure-devops-terraform --policy-arn arn:aws-cn:iam::aws:policy/AdministratorAccess --profile ychchen-china
```

### 2. Azure DevOps设置（3分钟）

1. **创建项目**：
   - 访问 https://dev.azure.com
   - 新建项目：`nginx-hello-world`

2. **导入代码**：
   - Repos > Import repository
   - 输入GitHub URL

3. **创建服务连接**：
   - Project Settings > Service connections
   - New service connection > AWS
   - 名称：`AWS-China-Connection`
   - 输入步骤1的AccessKeyId和SecretAccessKey
   - 区域：`cn-northwest-1`

4. **创建环境**：
   - Pipelines > Environments
   - 新建环境：`production`
   - 添加审批：你的用户账户

5. **安装扩展**：
   - Organization Settings > Extensions
   - 安装：Terraform (Microsoft DevLabs)
   - 安装：AWS Toolkit for Azure DevOps

6. **创建Pipeline**：
   - Pipelines > New pipeline
   - Azure Repos Git > 选择仓库
   - Existing YAML file > `/azure-pipelines.yml`
   - Run

## 测试部署

推送代码到main分支即可触发自动部署：

```bash
git add .
git commit -m "Test Azure DevOps deployment"
git push origin main
```

## 访问应用

部署完成后访问：
- ALB: `http://your-alb-dns-name`
- CloudFront: `https://your-cloudfront-domain`
