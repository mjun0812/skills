# mjun-principles

[English](README.md)

mjun-*のskillが共有するコードの書き方と作業の進め方の原則を、[`principles/`](principles/)に1原則1ファイルで置く。[`SKILL.md`](SKILL.md)の索引に、各原則をいつ読むかを記載する。

## 使い方

名前で指定したときや、[`mjun-implement`](../mjun-implement/README_ja.md)で実装を始めるときに索引を読む。作業に当てはまる原則と、手順で指定された原則の本文を読む。

`mjun-implement`の[`prepare_run.sh`](../mjun-implement/scripts/prepare_run.sh)はreviewer・verifier・debuggerの各担当に必要な原則の本文を手順の末尾に付けて渡す。

## 原則の追加と変更

原則を足すときは`principles/`にファイルを作り、索引にリンクと適用する場面を足す。ファイル名を変えるときは、索引と`prepare_run.sh`の参照も更新する。

## 動作

- repositoryの規約や周囲のコードを優先し、それだけでは決められないときに原則を使う。
- 仕上げに差分を関数単位で開き、各関数を先頭から読んで命名やコメントの規約と照らす。短い関数や補助関数も、1行でも変更したら全体を確認する。
- 原則を使って判断を変えたら、原則の名前と変更点を報告する。本体を読んでいない原則は挙げない。

## 依存

- 単独で使う場合、ほかのskillは不要。`mjun-implement`からは相対パスで読むため、併用する場合は同じ階層にinstallする。
- 必要なCLIはない。

## 出典

[cursor/plugins](https://github.com/cursor/plugins)のpstack(MIT License)の原則を元にしている。
