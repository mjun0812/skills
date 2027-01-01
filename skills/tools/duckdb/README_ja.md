# duckdb

[English](README.md)

DuckDB CLIで、レコードの集まりからなるデータファイル (JSONL・CSV・TSV・Parquet・レコード配列のJSON、agentのsessionログなど) を、schemaを確かめてから集計・点検・変換・結合する。

データファイルの件数・分布・キーや型・重複や欠損を調べるとき、複数ファイルを横断して集計するとき、形式を変換するとき、またはそのためにPython・awkのscriptを書こうとしたときに使う。S3・GCS・HTTPS上のファイルや、DuckDBの仕様確認にも使う。単一のJSONオブジェクト (設定やAPIレスポンス) から値を取り出すだけの場合 (jqで足りる) や、ファイルの編集には使わない。

## 使い方

- 「このJSONLにどんなキーがあって、重複や型の揺れがないか確認して」
- 「sessionログからtoolごとのエラー率を出して」
- 「この実験結果のCSVをmodelごとに平均して」
- 「このCSVをParquetに変換して」

## 動作

- 集計の前に `DESCRIBE` で列と型を確かめる。型が揃わない列は `json_type()` で内訳を見る。
- [S3・R2・GCS・HTTPS上のファイル](references/remote.md)はURLから直接読む。
- 入力ファイルは上書きせず、別のパスに書き出す。
- DuckDBに機能が無いと答える前と、構文や引数に確信が無いときは、DuckDB公式の全文検索indexを手元にcacheして検索する ([references/docs-search.md](references/docs-search.md))。
- [形式ごとの拡張と指定](references/formats.md)を確認し、座標系の付いた地理データを書き出すときは軸の順序を固定する。

## 依存

- `duckdb` CLI 1.5以降。docs検索のindexの取得には2.0以降が要る (取得したcacheは1.5でも読める)
- docs検索とリモートのファイルには、DuckDBの `httpfs` と `fts` extension (初回に自動でinstallされる)

## 出典

[duckdb/duckdb-skills](https://github.com/duckdb/duckdb-skills) (MIT License) の `read-file`・`query`・`convert-file`・`duckdb-docs`・`s3-explore` を1つにまとめ、agentが作業の途中で使う形に書き直した。docs検索の手順は `duckdb-docs` をもとにしている。

手順の詳細は[SKILL.md](SKILL.md)を参照。
