## 変更目的

レコードの bundle (`app/bundle.py`) に `manifest.json` で版を書けるようにし、取り込み (`import_bundle`) で対応していない版の bundle を断る。

## 守る不変条件

- `manifest.json` の無い古い bundle は、これまでどおり取り込む
- `manifest.json` 自体はレコードとして取り込まない
- 取り込めなかった bundle も削除する (これまでの挙動。送り元が再送する)

## 具体的な懸念点

- manifest の有無と版の扱い、既存の取り込みへの影響
