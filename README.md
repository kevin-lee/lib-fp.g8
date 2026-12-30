# lib-fp.g8
A [Giter8](https://www.foundweekends.org/giter8/) template for a functional Scala library. It generates an sbt 2 project that builds for the JVM, Scala.js and Scala Native, with [Cats](https://typelevel.org/cats/), [Cats Effect](https://typelevel.org/cats-effect/), [Kittens](https://github.com/typelevel/kittens), [Refined4s](https://github.com/kevin-lee/refined4s) and [Hedgehog](https://github.com/hedgehogqa/scala-hedgehog).

## Requirements

- JDK 17 or later, because the generated project uses sbt 2
- [sbt](https://www.scala-sbt.org/download/)
- [Node.js](https://nodejs.org/), to run the Scala.js tests
- [Clang and LLVM](https://scala-native.org/en/stable/user/setup.html), to build for Scala Native

## Generate a project

Run this command in the folder where you want to create the project:

```bash
sbt new kevin-lee/lib-fp.g8
```

It asks for a value for each [parameter](#parameters). Press Enter to use the default value. It then creates the project in a new folder with the name from `project_name`.

To skip the questions, give the values in the command. Parameters that you leave out get their default values.

```bash
sbt new kevin-lee/lib-fp.g8 \
  --repo_name=my-lib \
  --organization=com.example \
  --author_name="Your Name" \
  --author_email=you@example.com \
  --github_username=your-github-username
```

You can also use the Giter8 command-line tool with [Coursier](https://get-coursier.io/):

```bash
cs launch giter8 -- kevin-lee/lib-fp.g8
```

## Parameters

| Parameter | Default value | Description |
|---|---|---|
| `organization` | `com.your-domain` | The organization (group ID) of the published library |
| `organizationName` | (empty) | The display name of the organization |
| `author_name` | `Your Name` | The developer name in the published metadata |
| `author_email` | `some@email` | The developer email in the published metadata |
| `github_username` | (empty) | The GitHub user or organization that owns the repository |
| `repo_name` | `repo-name` | The GitHub repository name. Module names start with it, for example `my-lib-core`. |
| `project_name` | the value of `repo_name` | The name of the root project and of the generated folder |

The other parameters set versions: `sbt_version`, `scalaVersion`, `cats_version`, `cats_effect_version`, `kittens_version`, `refined4s_version` and `hedgehog_version`. [`default.properties`](src/main/g8/default.properties) has their default values.

If the generated project has a Git remote on GitHub, the build uses the owner and the repository name from that remote instead of `github_username` and `repo_name`. If you add the remote while sbt is running, run `reload` in the sbt shell.

## Build the generated project

```bash
cd my-lib
git init
sbt test
```

The template does not generate a `.gitignore` file. Add one that has at least `target/` before you commit.

Run these commands in the sbt shell:

| Command | What it does |
|---|---|
| `test` | Runs the tests on all platforms |
| `coreJVM/test` | Runs the tests on the JVM only |
| `coreJS/test` | Runs the tests on Scala.js only |
| `coreNative/test` | Runs the tests on Scala Native only |
| `fmt` | Formats the Scala sources with scalafmt |
| `scalafmtSbt` | Formats the sbt files with scalafmt |
| `chk` | Checks the Scala sources with scalafmt and Scalafix |

## Project layout

```
my-lib/
├── build.sbt
├── .scalafmt.conf
├── .scalafix-scala2.conf
├── .scalafix-scala3.conf
├── project/
│   ├── ProjectInfo.scala
│   ├── build.properties
│   └── plugins.sbt
└── modules/
    └── core/
        └── shared/
            └── src/
                ├── main/scala/
                └── test/scala/
```

- `project/ProjectInfo.scala` has the versions, the library dependencies and the settings that the modules share.
- sbt creates the `modules/` folders when it loads the build for the first time.
- Put code for all platforms in `modules/core/shared`. Put code for one platform in `modules/core/jvm`, `modules/core/js` or `modules/core/native`.

## Add a module or a dependency

To add a module, define it in `build.sbt`, and add its three projects to `.aggregate(...)` in `root`:

```scala
lazy val extra = module("extra", crossProject(JVMPlatform, JSPlatform, NativePlatform))
  .dependsOn(core % props.IncludeTest)

lazy val extraJvm    = extra.jvm
lazy val extraJs     = extra.js.settings(jsSettingsForFuture)
lazy val extraNative = extra.native.settings(nativeSettings)
```

To add a dependency, define it in `libs` in `project/ProjectInfo.scala`. sbt 2 has no `%%%`. Use `%%` for all Scala dependencies, and sbt adds the Scala.js or Scala Native suffix.
