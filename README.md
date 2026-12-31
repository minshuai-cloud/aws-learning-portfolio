# AWS Learning Portfolio

AWS と Linux のハンズオン学習記録です。実際に手を動かした内容、つまずいた点、確認方法、費用とリソースの片付けまで記録しています。

## Projects

| # | プロジェクト | 内容 | 状態 |
|---|---|---|---|
| 1 | [EC2 Static Website](ec2-static-website/README.md) | 東京リージョンで EC2 + Nginx の静的ページを公開。セキュリティグループ、EC2 Instance Connect、トラブルシューティングとリソースの片付けまで | 独立再現完了（2026-12-30、ローカルSSHは未完了） |
| 2 | [Linux System Check](linux-system-check/README.md) | EC2 上で Linux システム巡検スクリプトを作成。ディスク・メモリ・プロセス・サービス確認、ログ保存、文法エラーの特定と修正 | 第1回実施完了（2026-12-31） |

## 今後の予定（実施順）

1. Linux ユーザーと権限
2. S3 基礎と権限・セキュリティ
3. IAM（EC2 ロールで S3 アクセス）
4. VPC ネットワーク構築（公有/私有サブネット、IGW、NAT、ルートテーブル、NACL）
5. ALB、RDS、Auto Scaling、バックアップと災害復旧
6. CloudWatch 監視とアラート、Systems Manager、トラブルシューティング演習
7. Terraform によるインフラ構築と総合プロジェクト
