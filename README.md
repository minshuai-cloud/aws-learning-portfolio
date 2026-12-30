# AWS Learning Portfolio

AWS と Linux のハンズオン学習記録です。実際に手を動かした内容、つまずいた点、確認方法、費用とリソースの片付けまで記録しています。

## Projects

| # | プロジェクト | 内容 | 状態 |
|---|---|---|---|
| 1 | [EC2 Static Website](ec2-static-website/README.md) | 東京リージョンで EC2 + Nginx の静的ページを公開。セキュリティグループ、EC2 Instance Connect、故障排查、清理まで | 独立再現完了（2026-12-30） |

## 今後の予定（実施順）

1. Linux システム巡検スクリプト（EC2 上で実施）
2. Linux ユーザーと権限
3. S3 基礎と権限・セキュリティ
4. IAM（EC2 ロールで S3 アクセス）
5. VPC ネットワーク構築（公有/私有サブネット、IGW、NAT、ルートテーブル、NACL）
6. ALB、RDS、Auto Scaling、バックアップと災害復旧
7. CloudWatch 監視とアラート、Systems Manager、故障排查演習
8. Terraform によるインフラ構築と総合プロジェクト
