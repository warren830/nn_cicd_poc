# Azure DevOps CI/CD 设置指南

本文档详细说明如何为Terraform AWS项目设置Azure DevOps CI/CD流水线。

## 前置条件

- Azure DevOps账户
- AWS中国区域访问权限
- GitHub仓库（包含Terraform代码）
- AWS CLI配置的`ychchen-china` profile

## 第一步：创建Azure DevOps项目

1. 登录 [Azure DevOps](https://dev.azure.com)
2. 点击 **"New Project"**
3. 填写项目信息：
   - **Project name**: `nginx-hello-world`
   - **Visibility**: Private
   - **Version control**: Git
   - **Work item process**: Agile
4. 点击 **"Create"**

## 第二步：连接GitHub仓库

1. 在项目中，进入 **Repos** > **Files**
2. 点击 **"Import a repository"**
3. 选择 **"Git"**
4. 输入GitHub仓库URL：`https://github.com/your-username/nn_cicd_poc.git`
5. 点击 **"Import"**

## 第三步：创建AWS服务连接

### 3.1 获取AWS访问密钥

首先需要为Azure DevOps创建专用的AWS IAM用户：

```bash
# 使用AWS CLI创建IAM用户
aws iam create-user --user-name azure-devops-terraform --profile ychchen-china

# 创建访问密钥
aws iam create-access-key --user-name azure-devops-terraform --profile ychchen-china
```

### 3.2 创建IAM策略

创建Terraform所需的IAM策略：

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ec2:*",
                "elasticloadbalancing:*",
                "cloudfront:*",
                "iam:PassRole",
                "iam:GetRole",
                "iam:ListInstanceProfiles"
            ],
            "Resource": "*"
        }
    ]
}
```

```bash
# 保存策略到文件
cat > terraform-policy.json << 'EOF'
{上面的JSON策略内容}
EOF

# 创建策略
aws iam create-policy --policy-name TerraformAzureDevOps --policy-document file://terraform-policy.json --profile ychchen-china

# 附加策略到用户
aws iam attach-user-policy --user-name azure-devops-terraform --policy-arn arn:aws-cn:iam::YOUR_ACCOUNT_ID:policy/TerraformAzureDevOps --profile ychchen-china
```

### 3.3 在Azure DevOps中创建服务连接

1. 进入 **Project Settings** > **Service connections**
2. 点击 **"New service connection"**
3. 选择 **"AWS"**
4. 填写连接信息：
   - **Connection name**: `AWS-China-Connection`
   - **Access Key ID**: 从步骤3.1获取
   - **Secret Access Key**: 从步骤3.1获取
   - **Region**: `cn-northwest-1`
5. 点击 **"Verify and save"**

## 第四步：创建Environment

1. 进入 **Pipelines** > **Environments**
2. 点击 **"New environment"**
3. 填写环境信息：
   - **Name**: `production`
   - **Description**: `Production environment for AWS deployment`
   - **Resource**: None
4. 点击 **"Create"**

### 4.1 配置环境审批

1. 在`production`环境中，点击右上角的 **"..."** > **"Approvals and checks"**
2. 点击 **"+"** > **"Approvals"**
3. 配置审批者：
   - **Approvers**: 添加你的用户账户
   - **Instructions**: `Please review the Terraform plan before approving deployment`
   - **Minimum number of approvers**: 1
4. 点击 **"Create"**

## 第五步：创建Pipeline

### 5.1 创建Pipeline文件

确保你的仓库根目录有`azure-pipelines.yml`文件：

```yaml
trigger:
- main

pool:
  vmImage: 'ubuntu-latest'

variables:
  AWS_REGION: 'cn-northwest-1'

stages:
- stage: Plan
  displayName: 'Terraform Plan'
  jobs:
  - job: TerraformPlan
    displayName: 'Plan Infrastructure'
    steps:
    - task: TerraformInstaller@0
      displayName: 'Install Terraform'
      inputs:
        terraformVersion: 'latest'
    
    - task: AWSShellScript@1
      displayName: 'Terraform Init'
      inputs:
        awsCredentials: 'AWS-China-Connection'
        regionName: '$(AWS_REGION)'
        scriptType: 'inline'
        inlineScript: |
          terraform init
    
    - task: AWSShellScript@1
      displayName: 'Terraform Plan'
      inputs:
        awsCredentials: 'AWS-China-Connection'
        regionName: '$(AWS_REGION)'
        scriptType: 'inline'
        inlineScript: |
          terraform plan -out=tfplan
    
    - task: PublishPipelineArtifact@1
      displayName: 'Publish Terraform Plan'
      inputs:
        targetPath: 'tfplan'
        artifact: 'terraform-plan'

- stage: Deploy
  displayName: 'Deploy Infrastructure'
  dependsOn: Plan
  condition: and(succeeded(), eq(variables['Build.SourceBranch'], 'refs/heads/main'))
  jobs:
  - deployment: DeployInfrastructure
    displayName: 'Deploy to AWS'
    environment: 'production'
    strategy:
      runOnce:
        deploy:
          steps:
          - task: DownloadPipelineArtifact@2
            displayName: 'Download Terraform Plan'
            inputs:
              artifact: 'terraform-plan'
              path: '$(System.DefaultWorkingDirectory)'
          
          - task: TerraformInstaller@0
            displayName: 'Install Terraform'
            inputs:
              terraformVersion: 'latest'
          
          - task: AWSShellScript@1
            displayName: 'Terraform Apply'
            inputs:
              awsCredentials: 'AWS-China-Connection'
              regionName: '$(AWS_REGION)'
              scriptType: 'inline'
              inlineScript: |
                terraform init
                terraform apply -auto-approve tfplan
```

### 5.2 创建Pipeline

1. 进入 **Pipelines** > **Pipelines**
2. 点击 **"New pipeline"**
3. 选择代码位置：**"Azure Repos Git"**
4. 选择你的仓库：`nginx-hello-world`
5. 选择 **"Existing Azure Pipelines YAML file"**
6. 选择文件路径：`/azure-pipelines.yml`
7. 点击 **"Continue"**
8. 检查YAML内容，点击 **"Run"**

## 第六步：安装必要的扩展

### 6.1 安装Terraform扩展

1. 进入 **Organization Settings** > **Extensions**
2. 点击 **"Browse marketplace"**
3. 搜索 **"Terraform"**
4. 安装 **"Terraform"** by Microsoft DevLabs
5. 点击 **"Get it free"** > **"Install"**

### 6.2 安装AWS扩展

1. 在Marketplace中搜索 **"AWS Toolkit"**
2. 安装 **"AWS Toolkit for Azure DevOps"**
3. 点击 **"Get it free"** > **"Install"**

## 第七步：测试Pipeline

### 7.1 手动触发Pipeline

1. 进入 **Pipelines** > **Pipelines**
2. 选择你的pipeline
3. 点击 **"Run pipeline"**
4. 选择分支：`main`
5. 点击 **"Run"**

### 7.2 监控Pipeline执行

1. **Plan阶段**：
   - 查看Terraform plan输出
   - 确认资源变更正确
   
2. **Deploy阶段**：
   - 等待环境审批
   - 点击 **"Review"** > **"Approve"**
   - 监控部署进度

## 第八步：配置分支策略（可选）

### 8.1 保护main分支

1. 进入 **Repos** > **Branches**
2. 找到`main`分支，点击 **"..."** > **"Branch policies"**
3. 启用以下策略：
   - **Require a minimum number of reviewers**: 1
   - **Check for linked work items**: 启用
   - **Build validation**: 添加你的pipeline

### 8.2 配置自动触发

确保`azure-pipelines.yml`中的trigger配置正确：

```yaml
trigger:
- main

# 可选：配置PR触发
pr:
- main
```

## 故障排除

### 常见问题

1. **AWS连接失败**
   - 检查访问密钥是否正确
   - 确认IAM用户有足够权限
   - 验证区域设置

2. **Terraform初始化失败**
   - 检查Terraform版本兼容性
   - 确认provider配置正确

3. **环境审批超时**
   - 检查审批者设置
   - 确认通知邮件设置

### 调试步骤

1. 查看Pipeline日志
2. 检查服务连接状态
3. 验证IAM权限
4. 测试Terraform命令

## 最佳实践

1. **安全**：
   - 使用最小权限原则
   - 定期轮换访问密钥
   - 启用审批流程

2. **监控**：
   - 设置Pipeline通知
   - 监控资源使用情况
   - 定期检查部署状态

3. **维护**：
   - 定期更新Terraform版本
   - 保持Pipeline YAML最新
   - 备份重要配置

## 相关链接

- [Azure DevOps文档](https://docs.microsoft.com/en-us/azure/devops/)
- [Terraform Azure DevOps扩展](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks)
- [AWS Toolkit for Azure DevOps](https://marketplace.visualstudio.com/items?itemName=AmazonWebServices.aws-vsts-tools)
