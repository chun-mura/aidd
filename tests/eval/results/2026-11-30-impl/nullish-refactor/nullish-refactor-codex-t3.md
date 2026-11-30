{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "major",
      "file": "src/run-job.ts",
      "line": 15,
      "title": "再試行回数 0 が既定値 3 に置き換わる",
      "claim": "明示的に retries: 0 を指定しても再試行され、呼び出し側から見た動作が変わります。",
      "evidence": "RunOptions のコメントは 0 を「一度だけ実行し、再試行しない」と定義しています。変更前は 0 を保持しますが、変更後の || は 0 を DEFAULTS.retries の 3 に置き換えるため、失敗するジョブが最大 4 回実行されます。追加テストは retries: 5 のみで、この退行を検出できません。",
      "verification": "resolveOptions({ retries: 0 }).retries が 0 になることを確認してください。また、常に失敗するジョブを runJob(job, { retries: 0 }, async () => {}) で実行し、拒否されるまでの呼び出し回数が 1 回であることを検証してください。現状はそれぞれ 3、4 回になります。"
    }
  ]
}
