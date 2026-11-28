# 再検証のチェックリスト

[運用手順の再検証のマトリクス](../../../docs/assurance/operations.md#再検証のマトリクス) を、変更の都度たどるための確認表。`未検証` に戻った主張を、判定者が判定し所有者が承認するまで `適合` と報告しない。

- [ ] 変更した項目を1つ以上チェックし、マトリクスの該当行をすべて読んだ (片方だけで止めない)
- [ ] 影響する主張IDを列挙し、状態を `未検証` に戻した (日時を記録)
- [ ] 記録した対象版 (OS・基盤・Docker・proxy image の digest・runner image の digest・harness・モデル・policy の digest・aidd の版・SHA) を新しい値に更新した
- [ ] 該当する試験を、記録の対象版と同じ版で実行した (`npm run test:docker` は `AIDD_DOCKER_TESTS=1` と再ビルドしたイメージで)
- [ ] `bash tests/assurance/recovery-test.sh` を実行した (fixture だけの成功であることを報告に明記する)
- [ ] 所属する fixture 試験を実行した (`acceptance-test.sh`・`release-gate-test.sh`・`evidence-test.sh`・`runtime-record-test.sh`)
- [ ] 形式検証に影響するなら `bash tests/assurance/formal-test.sh` (手動) を実行した
- [ ] 実 run の記録があれば、`check_run_record.py --limits <run>/limits.json` で検査した
- [ ] 証拠の期限 (既定90日、配布の検証は `max_age_days`) を記録の先頭に書いた
- [ ] 証拠に秘密・プロンプト本文・本番データ・顧客データが含まれないことを確かめた
- [ ] 実施者 (開発の実行) と判定者を分けた。判定者が判定し、結果を記録に書いた
- [ ] 所有者が承認し、承認者・承認日・次の見直し日を記録した
- [ ] 例外が必要なら、所有者だけが書いた (期限は最長90日、`例外` が「不可」の主張は対象外)
- [ ] 上のすべてが済むまで、報告で `適合` と書いていない

## 報告の書き方

- 再検証が済んだ主張だけを、判定者の判定と日付つきで報告する
- 未実施の試験は「未確認」と書く
- fixture だけの成功は、実環境の成功として報告しない
