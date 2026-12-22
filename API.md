# Addon Mender API (version 1)

A fix is registered with `AddonMender.AddFix(spec)`, from a snippet or from a fix-pack addon
(`## Dependencies: AddonMender`). It returns the fix, or `nil, why`.

| Field | |
|---|---|
| `id` | unique, letters, digits, `.` `_` `-`. In a snippet, defaults to the snippet's id. |
| `target` | the addon folder it fixes. In a snippet, defaults to the snippet's. |
| `title` | shown in status. In a snippet, defaults to the snippet's. |
| `versions` | target versions you tested: exact (`"1.60.1.04"`) or a prefix ending in `*` (`"1.60.*"`). |
| `fits()` | true if the thing you hook is still there with the shape you expect; else `false, "why"`. |
| `apply(fix)` | does the fix; returns `"applied"` or `"notneeded"` (the target already does it), or nil to set the status later with `AddonMender.SetStatus(fix, status, why)`. |
| `verify(fix)` | optional self-test for `/amend test`: returns `ok, "detail"`. |
| `options` | optional `{ { key, default } }`; read with `AddonMender.GetOption(fix, key)`. |

`apply` runs once the target has loaded, only when the target's version is listed and `fits()` is true; else the
fix is "no longer fits" and the player gets one warning. Everything runs under `pcall`.

Helpers: `AddonMender.Log("basic"|"verbose", msg)`, `AddonMender.Warn(msg)`, `AddonMender.API_VERSION`.

Use runtime hooks (`hooksecurefunc` on the target's tables, post-hooks); never edit or copy the target's code.
