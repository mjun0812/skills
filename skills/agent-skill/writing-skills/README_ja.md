# writing-skills

[English](README.md)

agent skillを作成・編集・レビューする。どの場合も、判断の根拠はsubagentに実行させて観察した挙動に置き、`SKILL.md`を読んで立てた予想は根拠にしない。

`SKILL.md`は依頼の種類からplaybookを1つ選ぶだけの入口で、手順は`playbooks/`、文の書き方は`principles/`に分けてある。agentは、依頼に当たるplaybookと、そのplaybookが指す原則だけを読む。

## 使い方

- 「skillを作って」
- 「このskillを直して」
- 「このskillをレビューして」「このskillを評価して」
- deploy前にskillの動作を確かめるとき

## 動作

| 依頼                  | playbook              | 内容                                                                                                                              |
| --------------------- | --------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| 新しいskillを作る     | `playbooks/create.md` | skillなしのagentの失敗を観察し、その失敗に対処する文だけを書き、skillありで失敗が消えたことを確かめる。失敗が現れなければ書かない |
| 既存のskillを直す     | `playbooks/edit.md`   | 変更の種類からテストを決め、変更前と変更後を同じテストで比べる                                                                    |
| 既存のskillのレビュー | `playbooks/review.md` | skillを編集せず、ファイルの確認、シナリオテスト、trigger testの結果から、問題ごとに根拠と修正案を報告する                         |

テストは変更の種類で決める。結果が変わりえないテストは実行しない。

| 変更                                                   | テスト                                        |
| ------------------------------------------------------ | --------------------------------------------- |
| descriptionを書いた、または変えた                      | trigger test (`playbooks/trigger-test.md`)    |
| agentの行動を変える本文を書いた、または変えた          | シナリオテスト (`playbooks/scenario-test.md`) |
| agentの行動を変えない (誤字、整形、リンクやパスの修正) | なし                                          |

- **trigger test**: 発動すべき場面と紛らわしい隣接場面を10件前後作ってユーザーに確認し、skillの一覧(nameとdescriptionだけ)を渡したsubagent 5つに、どのskillを読み込むかを並列で答えさせる。main sessionと別のclientのCLI(Claude Codeなら`codex exec`、Codexなら`claude -p`)でも同じpromptを5回試し、CLIが無ければskipする。期待どおりだったのが5回中3回以下の場面があれば問題にする。ここまでは、名前とdescriptionを見せて答えさせる模擬選択である。skillの入口(`name`、`description`、呼び出し方)を変えたときは、ユーザーが書く言い回しの依頼を、題材のrepositoryで実際のsession(`claude -p`、`codex exec`)へ1件ずつ渡し、最初に読み込まれたskillと、依頼の成果を別々に採点する。各1回から始め、期待や変更前と違った依頼だけを各5回実行する。
- **シナリオテスト**: 同じシナリオを、skillなしとskillありのsubagentに一時ディレクトリの中で実行させて比べる。外部へ書き込む手順(push、PRやIssueの作成、投稿)は実行させない。
- git管理下のskillでは、`scripts/description-changed.sh`がdescriptionを変えたかどうかを判定する。

原則は次の6つ。

| 原則                                | ファイル                                 |
| ----------------------------------- | ---------------------------------------- |
| 観察してから書く                    | `principles/observe-before-writing.md`   |
| descriptionに用途と発動条件を書く   | `principles/description-is-a-trigger.md` |
| 形式を失敗に合わせる                | `principles/match-form-to-failure.md`    |
| 抜け道を塞ぐ                        | `principles/close-loopholes.md`          |
| contextに置く価値のある文だけを残す | `principles/earn-context.md`             |
| skillだけで完結させる               | `principles/self-contained.md`           |

## 依存

- subagent: シナリオテストとtrigger testに使う。
- 任意: `codex`、`claude`は、別のclientでのtrigger testと、実際のsessionでの読み込みの確認に使う。無ければその部分をskipする。
- 任意: `git`は`scripts/description-changed.sh`がdescriptionを変えたかどうかを判定するのに使う。

手順の詳細は[SKILL.md](SKILL.md)を参照。
