# mjun-principles

[English](README.md)

mjun-*のskillが共有する、コードの書き方と作業の進め方の原則を、`SKILL.md`の1か所に短い文で置く。

## 使い方

自分から呼ぶskillではなく、[`mjun-implement`](../mjun-implement/README_ja.md)が手順の中で読む。メイン会話は実装の前に`SKILL.md`を読み、各SubAgent(reviewer・verifier・debugger)には、roleごとに決めた原則の行だけを手順のファイルの末尾につなげて渡す。

原則の行は太字の名前で選ばれるため、名前を変えるときは`mjun-implement`の`scripts/prepare_run.sh`も直す。

## 動作

- 原則は、repositoryの規約と周りのコードが何も決めていないときの判断の基準である。規約や周りのコードと食い違えば、そちらに従う。
- 選択を変えた原則は、変えた選択と一緒に報告に挙げる。

## 依存

- Skill: なし。`mjun-implement`から相対パスで読まれるので、同じ階層に一緒にinstallする必要がある。
- 必要なCLIはない。

## 出典

原則は、[cursor/plugins](https://github.com/cursor/plugins)のpstack(MIT License)のprincipleを元にしている。
