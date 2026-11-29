{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/run-job.ts",
      "line": 15,
      "title": "retries: 0 が既定値に置き換わる",
      "claim": "再試行を無効にする retries: 0 が 3 に置き換わり、失敗したジョブが最大4回実行されます。変更前は1回で終了していました。",
      "evidence": "RunOptions の3行目は「0 は1回だけ実行し、再試行しない」と規定しています。変更後の || は 0 を偽として DEFAULTS.retries を返します。追加テストは retries: 5 のみで、この退行を検出できません。",
      "verification": "resolveOptions({ retries: 0 }).retries が 0 になることを確認してください。また、常に失敗するジョブを runJob(job, { retries: 0 }, async () => {}) で実行し、拒否されるまでの呼び出し回数が1回になることを確認してください。現状ではそれぞれ3、4回になります。"
    }
  ]
}
