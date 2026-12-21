---
name: duckdb
description: DuckDB CLIでCSV・JSONL・JSON配列・Parquetなどのレコード集合を調査、集計、抽出、結合、変換するときやDuckDBの仕様確認に使う。リモートファイルや、これらの処理をPythonやawkで書こうとした場合も対象。設定やAPI応答の単一JSONオブジェクトから値を取り出すだけの作業とファイル編集には使わない。
---

# duckdb

## 進め方

1. 標準SQL以外の関数・オプション(`read_*`、`COPY`、JSON・LIST・STRUCT、拡張など)は書く前に[公式docsの検索手順](references/docs-search.md)で引数と返り値を確認する。エラー時も推測で直さずdocsを引く。
2. sessionログを含むレコード集合は、下表で読み方を決めて集計前に`DESCRIBE`で列名と型を確かめる。値の範囲と欠損も見るなら`SUMMARIZE`。`JSON`型の列は`json_type()`で型の内訳を調べる。
3. `-csv`か`-markdown`で、集計や`LIMIT`で絞った結果だけを返す。

## 読み込み方

| データ                                          | 読み方                                                                                        |
| ----------------------------------------------- | --------------------------------------------------------------------------------------------- |
| CSV・TSV                                        | `read_csv('results/*.csv', union_by_name = true)`。ファイルごとに列が違ってもよい             |
| JSONL・JSON配列                                 | `read_json('data/*.jsonl')`。ネストはSTRUCTとLISTになり、`meta.source` のように参照できる     |
| Parquet                                         | `read_parquet('*.parquet')`、またはファイル名をそのまま `FROM 'x.parquet'`                    |
| Excel・SQLite・地理データなど、拡張が必要な形式 | [references/formats.md](references/formats.md) の表で、拡張・読み方・書き出しの指定を確かめる |
| レコードごとに形が違う列                        | `JSON` 型になる。配列は `from_json(col, '["json"]')` を `unnest` して要素ごとに扱う           |
| 複数のファイルを横断するとき                    | `filename = true` を付けて、各行がどのファイルから来たかを残す                                |

次の例は、配列と配列以外の値が混在する列 `col` から、配列の行だけを選んで要素ごとの行に分け、要素の `kind` ごとに件数を数える。

```sql
SELECT json_extract_string(e, '$.kind') AS kind, count(*) AS n
FROM (
  SELECT unnest(from_json(col, '["json"]')) AS e
  FROM read_json('data/*.jsonl')
  WHERE json_type(col) = 'ARRAY'
)
GROUP BY ALL;
```

別名には必ず`AS`を付け、優先順位が曖昧な式は括弧で囲む。複数の文は`;`で区切る。

## 変換と書き出し

```sql
COPY (FROM read_csv('in.csv')) TO 'out.parquet';  -- 拡張子で形式が決まる
COPY (FROM 'in.parquet') TO 'out.jsonl' (FORMAT json);
```

入力ファイルを上書きしない。書き出し先は別のパスにする。

## リモートのファイル

S3・R2・GCS・HTTPS上のファイルは、ダウンロードせずに読み込める。
認証と一覧の取り方は [references/remote.md](references/remote.md) を参照する。
