# Patina

Start a [Pi](https://pi.dev/) coding session in a terminal, follow it from a browser, and send the next message to the same running agent. Patina uses [ZMX](https://zmx.sh/) to keep the terminal alive. It doesn't copy the conversation into a separate chat service.

![Patina showing an assistant reply, a collapsed tool call and a live image preview](docs/media/desktop.png)

[Watch the short demo](https://github.com/rrvsh/patina/raw/refs/heads/prime/docs/media/tour.mp4) · [Mobile view](docs/media/mobile.png) · [Reference](docs/guide.md)

The screenshots and recording use a synthetic conversation in the real browser UI. The recording is sped up.

## Try it without an account

On macOS or Linux with [Nix flakes](https://nix.dev/concepts/flakes.html) enabled:

```sh
git clone https://github.com/rrvsh/patina.git
cd patina
nix develop -c just demo
```

Open **http://127.0.0.1:18448/** and select **App icon**. This disposable example streams a signed image, lets you inspect tool output and uses temporary settings. It cannot answer prompts. Stop it with Ctrl+C.

## Connect a real session

Install Pi and sign in to a provider first. Use a recent ZMX, Fish and Node.js. The first snapshot was tested with Pi 1.10, ZMX 1.0.x and Node 24. The Nix package supplies the daemon's dependencies, not your Pi installation or credentials.

From the checkout, build Patina and register its Pi extension once:

```sh
nix build
pi install "$PWD"
```

Keep the checkout in place. Start the server in one terminal:

```sh
./result/bin/patina
```

In another terminal, start a new session. Keep `zmx-thread` and `zmx` on Pi's PATH. If you already have ZMX installed, you can skip `nix develop`.

```sh
nix develop
export PATH="$PWD/result/bin:$PATH"
ZMX_SESSION_PREFIX= zmx attach work
# At the new shell prompt:
pi
```

Open **http://127.0.0.1:8454/** and select **work**. Send a message, then compare the reply with the terminal. Existing Pi sessions need `/reload` to load the extension. Don't register the same bridge twice.

- **Browser:** Enter sends or steers, Alt+Enter queues a follow-up, Shift+Enter adds a line. Select a host's **+** to start another session. That host's login Fish must be able to find `pi`.
- **Terminal:** run `./result/bin/zmx-picker` outside ZMX. Filter with `/`, open with Enter, create with `n`, quit with `q`. [All keys](docs/guide.md#keys).
- **Other machines:** use an SSH tunnel or configure [private networking](docs/guide.md#network). `ZMX_PICKER_HOSTS` adds SSH peers; leave it unset for local sessions only.

**No application login.** Anyone able to reach the listener can read and direct agents, see tool output and start sessions. Use a trusted single-user machine. Never publish the port or use a public tunnel. Review the [file sharing rules](docs/guide.md#local-markdown-files) before linking files. Set `PI_WEB_DISABLE=1` before launching Pi to keep a session out of the web interface.

## Home Manager (optional)

Add `inputs.patina.url = "github:rrvsh/patina";` to your flake and import the module in a Home Manager configuration with `inputs` in scope:

```nix
{
  imports = [ inputs.patina.homeManagerModules.default ];
  services.patina = {
    enable = true;
    settings = { afterSend = "preserve"; followAtBottom = true; };
  };
}
```

This runs `patina` under launchd or the systemd user manager. Stop any manual server first. Install the Pi extension separately. The module does not configure SSH, firewall rules, Tailscale Serve or model credentials. See [settings](docs/guide.md#settings) and the [module options](nix/home-manager.nix).

## Development

```sh
nix develop
just check       # format checks, Clippy, tests and the HTTP/SSE fixture
just build       # installable package in result/
```

| Directory | Responsibility |
| --- | --- |
| `rs/` | Rust daemon, terminal picker, web server and host discovery |
| `pi/` | Pi extension: session status, streaming, message delivery and moves |
| `py/` | PTY startup, session tracking and transfer |
| `web/` | HTML templates, browser assets and settings schema |
| `nix/` | Package, development shell and Home Manager module |
| `tests/` | Cross-component HTTP and streaming checks |

The daemon reads Pi's active conversation branch through a private socket, not a terminal scrape. The browser receives server-sent events. Remote peers use `zmx-pickerd peer` over SSH. [How discovery, delivery and recovery work](docs/guide.md#network).

[Changes](CHANGELOG.md) · [MIT license](LICENSE) · [Cozette](https://github.com/slavfox/Cozette) · [htmx](https://htmx.org/)
