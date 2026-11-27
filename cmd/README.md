# Windows batch examples

Requires CMD and CrestivellCli.exe. All wrappers share `..\find-cli.cmd`. It checks an explicit `CRESTIVELL_CLI` override, then `..\..\CrestivellCli.exe` relative to this CMD directory, PATH, and standard Program Files installation locations. Paths are independent of the current working directory. A missing CLI returns exit code 2. Set `CRESTIVELL_CLI` to an executable path to override it (without surrounding quotes in the value). For MSI installations select the Client component to install the CLI.

Set connection settings in CMD or through your build system's secret store:

```bat
set "CRESTIVELL_URL=http://127.0.0.1:8787"
set "CRESTIVELL_API_KEY=<sign-scoped key>"
sign-file.cmd "application.exe" "signed-application.exe" "release"
sign-digest.cmd "<64 hex digits>" "application.exe" "release"
crestivell.cmd config --pretty
crestivell.cmd health
```

Use `call` when invoking these wrappers from another batch file, then check `errorlevel`. CLI exit codes are preserved. Use trusted HTTPS for remote servers. CMD applies its normal quoting and environment-expansion rules. Paths with spaces are supported.

The final label argument is optional: omit it to use `CRESTIVELL_CERT_LABEL`. Digest signing also inherits `CRESTIVELL_CERT_THUMBPRINT`; its filename remains an explicit argument. To override the thumbprint, use `crestivell.cmd sign --digest ... --name ... --thumbprint ...`. Connection, remote-HTTP and TLS-pin settings are handled by the CLI. Run `crestivell.cmd env --pretty` to inspect effective settings with the API key redacted. See the parent README for the full variable list; `.env` files are not automatically loaded.

Upload accepts the formats supported by the installed CLI/server. Verify signed outputs with SignTool. Digest signing writes a receipt to stdout without embedding a signature in a file. See the parent README for shared guidance.

## Detached CMS, trust lists and legacy drivers

Use Crestivell CLI and Server 0.99.3.26 or later. Set the connection URL, signing key and certificate label in the environment. For detached CMS, set `CRESTIVELL_CERT_THUMBPRINT` to the expected signing certificate's SHA-1 or SHA-256 fingerprint. For the Windows formats, put Windows SDK SignTool on PATH and use a signer trusted by Windows.

Run these examples from this folder against inputs in a writable workspace. Each creates a new file beside its input and returns the verifier's exit status. Choose a fresh output location for a repeat run.

```bat
set "CRESTIVELL_CERT_LABEL=release"
sign-detached.cmd "C:\work\archive.zip"
sign-stl.cmd "C:\work\policy.stl"
sign-vxd.cmd "C:\work\driver.vxd"
```

- **Detached CMS** creates `archive.zip.p7s` and checks the original bytes and expected signer with `verify-detached`. The same command accepts an ISO image or any other file from 1 byte through 50 MiB, subject to the server limit. Keep both files for verification.
- **Windows certificate trust list** takes a genuine certificate trust list and writes `policy.signed.stl`. The output preserves the CTL content and replaces its signer and timestamp. The example verifies the new file with Windows Authenticode policy.
- **Windows 9x virtual device driver** uploads the original LE driver. The server creates and signs a SHA-256 catalog automatically. The example saves `driver.vxd.cat` and asks SignTool to verify the original driver as a member of that catalog. Distribute both files together.
