# skillだけで完結させる

skillは単体でinstallされ、別のrepositoryや別のclientで使われる。読んだagentが、そのskillのディレクトリにあるものだけで最後まで進められるようにする。

- skillが使うファイルは、すべてskillディレクトリの中に置く
- 本文が参照するファイル、script、コマンドを実在させる
- 同梱のscriptは、`bash scripts/tool.sh` のようにインタプリタ経由で呼ぶ。pluginのパッケージャが実行ビットを取り除くことがあり、パスを直接指定すると `Permission denied` で失敗する
- 手順の中で別のskillを読み込むときは、tool callを明示する (「Skill toolで `git-commit` を呼ぶ」)。文中で名前を挙げるだけでは、読み込まれるとは限らない。`@` でファイルを埋め込まない
- ユーザーが起動するskill (`disable-model-invocation: true`) はSkill toolで呼べない。ユーザーに実行を依頼するよう書く
- 何をもって完了とするかと、副作用 (commit、push、PRやIssueの作成、外部への投稿) の範囲を書く
