# mjun-research

[English](README.md)

日英の公開資料を調べて、根拠と出典を添えて回答する。技術の全体像をつかみたいときや、複数の選択肢を比較したいときに使う。

## 使い方

- `mjun-research DuckDB`で、用途、仕組み、開発の経緯、第三者の解説、類似製品との違いを調べる。
- `mjun-research --dry-run DuckDBとSQLiteの使い分け`で、検索を始める前に調査の問いと日英の検索語、資料の種類を確認する。

## 動作

問いごとに一次資料と第三者の解説を読み、反例や直近の変更を確かめる。結論と根拠を先に示し、資料間の食い違いや未解決の点を明記する。重要な主張は参照番号で出典と結び付ける。

調査結果は回答として返す。ほかの手順に組み込む場合、出力形式は呼び出し元で指定できる。ファイルへの保存や画像の取得も呼び出し元が行う。

## 必要な環境

Web検索とページ本文の取得ができる環境。計画だけを作る場合はどちらも不要。

## 出典

[llm-wiki-templateのresearch-to-inbox](https://github.com/mjun0812/llm-wiki-template/tree/main/.agents/skills/research-to-inbox)から調査手順を切り出した。
