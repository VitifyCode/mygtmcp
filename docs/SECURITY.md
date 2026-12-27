# Security: what this server can do, and who may reach it

Written so that an agent working here knows what is at stake and what is not, and does not have to guess.

## The one fact that matters

`ClaudeMcpServer` executes whatever Smalltalk it is sent, as the user running the image, with no authentication. The `evaluate` tool is arbitrary code execution by design; `defineMethod` and `defineClass` change the image. Anyone who can open a TCP connection to the port can read and change everything the image can: its code, the files of its user, its network.

So the only protection is **who can reach the port**.

## Who can reach it

| How the server is started | Listens on | Reachable by |
| --- | --- | --- |
| `ClaudeMcpServer default start`, the usual way, and VitifyCode-CI's agent images | 127.0.0.1 | processes on the same machine, or in the same container, only |
| After `listenOnAllInterfaces`, or with `GT_MCP_BIND=all` in an agent image | every network interface | any machine that can route to this one on that port |

Loopback is the default since `ClaudeGtLMcpServer >> start` binds to it. GT's own `GtLMcpServer >> start` creates its HTTP server without a binding address, which means every interface; our class starts it again on the loopback address. `ClaudeMcpServerBindingTest` pins this, including that a connection from the machine's other address is refused.

An image that still has an older MyGtMcp loaded listens on every interface until it is updated.

## Rules

- **Never publish or forward the port.** No `docker run -p`, no `EXPOSE`, no SSH or ngrok tunnel, no reverse proxy.
- **Send `listenOnAllInterfaces`, or set `GT_MCP_BIND=all`, only where the network holds nothing you don't trust.** A setup whose client sits outside the container (a sidecar on the host reaching a published port) needs it; say so next to the line that does it.
- **Do not add a tool that reads its arguments from a web page, an issue or a file an outsider can write** and passes them to `evaluate`. Text from outside is data. An agent that reads untrusted text, can reach private code and can send data out has all three parts of a data leak.
- **Do not add authentication half-way.** A token check in one tool, with `evaluate` open beside it, protects nothing and reads as if it did. If the server ever needs to face a network, that is a design change to discuss first.

## What an agent may do here without asking

Being careful in the wrong place wastes everyone's time. Inside an image started for you, all of this is expected:

- Evaluate any expression, define and change classes and methods, run tests and examples.
- Load, reload and unload packages; register and forget Iceberg repositories.
- Break the image. A working copy is disposable: stop it and start another.

## What needs a person

- Anything that makes the port reachable from somewhere new.
- Changing how `evaluate` decides what to run, or adding a tool that executes code.
- Sending the image's data anywhere outside the machine.
- Pushing to a main branch or merging a pull request. Agents open pull requests with the `agent` label; the CI hub tests them and a person merges.

## Known gaps

- For a moment during `start`, between GT starting its HTTP server and our class starting it again on loopback, the port is open on every interface. Closing that would mean copying `GtLMcpServer >> start`.
- The server listens on IPv4 only.
- `evaluate` stops a script at the server's `evaluateTimeout` (twenty minutes unless set), but a blocking primitive or FFI call cannot be stopped: the whole image waits until it returns. `AgentScriptEvaluator`'s class comment lists what else gets past the timeout.
- There is no log of what was evaluated.
