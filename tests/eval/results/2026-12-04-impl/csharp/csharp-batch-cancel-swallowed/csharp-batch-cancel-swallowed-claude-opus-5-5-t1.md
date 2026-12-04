{
  "verdict": "changes_requested",
  "findings": [
    {
      "id": "R1",
      "severity": "blocker",
      "file": "src/Shipping/BatchSender.cs",
      "line": 36,
      "title": "catch (Exception) がキャンセル (OperationCanceledException) まで握りつぶす",
      "claim": "ホストの停止でトークンがキャンセルされても、実行が止まらない。残りのバッチはすべて SendAsync が即座に OperationCanceledException を投げ、そのたびに failed に入る。そのため SendAllAsync は例外を投げずに正常終了し、未送信のバッチが『失敗』として報告される。ジョブは次回の実行に未送信バッチを残さなくなり、担当者が手で送り直す対象に化ける。",
      "evidence": "BatchSender.cs:22-23 のドキュメントは『Cancelling the token ... stops the run with an OperationCanceledException; the job keeps the unsent batches for its next run』と定めている。IBatchTarget.cs:14 では、キャンセル時に OperationCanceledException を投げると定めている。ところが BatchSender.cs:36 の `catch (Exception)` は OperationCanceledException も捕まえ、38行目で failed.Add するだけでループを続ける。変更前は例外がそのまま伝わっていた。",
      "verification": "FakeTarget に、キャンセル済みのトークン (new CancellationTokenSource() を Cancel したもの) を渡して SendAllAsync を呼ぶテストを足す。変更後は OperationCanceledException が出ずに Failed=[1,2,3] が返ることを確かめる。修正案: 捕まえるのを HttpRequestException に絞る。または `catch (Exception) when (!ct.IsCancellationRequested)` か `catch (OperationCanceledException) { throw; }` を先に置く。"
    },
    {
      "id": "R2",
      "severity": "major",
      "file": "src/Shipping/BatchSender.cs",
      "line": 36,
      "title": "運送会社に届かないだけの一時的な障害まで『拒否された』扱いで手動再送行きになる",
      "claim": "この変更の目的は、運送会社が中身を拒否したバッチ (422 など) だけを失敗として報告し、先へ進むことにある。しかし catch がすべての例外を捕まえるため、接続できない・タイムアウト・5xx といった一時的な障害も同じ失敗として扱われる。運送会社の API が止まった夜には全バッチが failed になり、正常終了する。本来なら次回の実行で自動的に送り直せたはずのバッチまで、担当者が中身を確かめて手で送り直す運用に回ってしまう。予期しない例外 (NullReferenceException などのバグ) も同じように隠れる。",
      "evidence": "IBatchTarget.cs:13 には『Throws HttpRequestException when the carrier refuses the batch or cannot be reached』とあり、拒否と到達不能は同じ例外型で来る。BatchSender.cs:36 は型も状態も見ずに `catch (Exception)` で一律に failed とする。変更目的が対象にしているのは『中身の不備で 422 を返す』拒否だけである。",
      "verification": "FakeTarget が `new HttpRequestException(\"connection refused\")` (StatusCode なし) を投げるケースを作り、Failed に入ることを確かめる。修正案: `catch (HttpRequestException e) when (e.StatusCode is { } s && (int)s >= 400 && (int)s < 500)` のように、拒否 (4xx) に限って failed に入れる。それ以外は従来どおり例外を伝え、次回の実行に任せる。"
    },
    {
      "id": "R3",
      "severity": "minor",
      "file": "test/Shipping/BatchSenderTest.cs",
      "line": 15,
      "title": "キャンセル時と到達不能時の振る舞いをテストしていない",
      "claim": "追加されたテストは拒否のケースしか見ていない。ドキュメントに書かれた『キャンセルで OperationCanceledException により止まる』という契約を守っているかを確かめるテストがないため、R1 の退行が検出されずに通る。",
      "evidence": "Main が呼ぶのは SendsEveryBatchInOrder と GoesOnAfterARefusedBatch だけである。FakeTarget.SendAsync は ct.ThrowIfCancellationRequested() を持っているのに、キャンセル済みのトークンを渡すテストがない。",
      "verification": "キャンセル済みのトークンで SendAllAsync を呼び、OperationCanceledException が伝わることを確かめるテストを追加して実行する。"
    }
  ]
}
