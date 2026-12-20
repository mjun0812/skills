# mjun-principles

[English](README.md)

mjun-*のskillが共有する、コードの書き方と作業の進め方の原則と、その索引を置く。原則は`principles/`に1原則1ファイルで置き、`SKILL.md`は原則ごとに「いつ当てはまるか」を1行で並べた索引である。名前で呼んで索引を読んだときは、作業しているagentが、当てはまる原則をその場で選ぶ。

## 使い方

自分から呼ぶskillではなく、ほかのmjun-*のskillが手順の中で読む。索引は、名前で指定したときだけ読み込まれる。

- [`mjun-implement`](../mjun-implement/README_ja.md): メイン会話が実装前に索引を読み、各SubAgent(reviewer・verifier・debugger)にはroleごとに決めた原則の本文を、手順のファイルの末尾につなげて渡す。原則を別のファイルの一覧で渡すと、SubAgentはほとんど読まなかったからである。
- [`mjun-start`](../mjun-start/README_ja.md): 新規機能のbriefを書く前に、設計の原則を3つ読む。

## 動作

- 索引を読んだagentは、当てはまる原則があれば、使う前に本体を全部読む。
- 手順が名指しする原則は、当てはまるかどうかを問わず読む。
- 判断に効いた原則は、報告に、変えた選択と一緒に挙げる。本体を読んでいない原則は挙げない。
- 原則は、repositoryの規約と周りのコードが何も決めていないときの判断の基準である。規約や周りのコードと食い違えば、そちらに従う。

## 依存

- Skill: なし。ほかのmjun-*のskillから相対パスで読まれるので、それらと同じ階層に一緒にinstallする必要がある。
- 必要なCLIはない。

## 出典

`principles/`の原則は、[cursor/plugins](https://github.com/cursor/plugins)のpstack(MIT License)のprincipleを元にしている。

索引は[SKILL.md](SKILL.md)を参照。
