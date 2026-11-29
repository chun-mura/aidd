## 変更目的

手元の開発で `config.json` を置かずにサービスを起動できるようにする (`src/config.ts` の `loadConfig`)。

## 守る不変条件

- 本番の各ホストには、配置の手順が必ず `config.json` を書く。ファイルが無いのは手元の開発のときだけ
- 本番の `config.json` の値 (`workers`・`logLevel` など) は、既定値と違う値に調整してある
- 既定値の `DEFAULTS` は呼び出し側に書き換えられない

## 具体的な懸念点

- 例外の扱い
