# Your first package

A small snack stand: the player walks up, presses E, pays $5.00 from the bank and gets a bottle of water. It shows the parts most packages need: a place in the world, a request to the server, money, items, texts and a setting for the owner.

The client asks, and the server checks and answers.

## Files

```
my_snacks/
  fxmanifest.lua
  config.lua
  settings.json
  server.lua
  client.lua
  locales/en.json
```

```lua
-- fxmanifest.lua
fx_version 'cerulean'
game 'gta5'

version '1.0.0'
fsx_sdk '>=1.0.0 <2.0.0'

-- What the package may do. The server owner approves it.
fsx_requires { 'identity', 'economy', 'inventory' }
fsx_grants { 'profile.read', 'money.charge', 'money.pay', 'inventory.grant', 'operation.read', 'operation.resolve' }
fsx_budgets { 'pay_per_call=10000', 'pay_per_hour=100000', 'grant_items_per_hour.water=200' }
dependency 'fsx_lib'

fsx_settings 'settings.json'
shared_script 'config.lua'
shared_script '@fsx_lib/modules/options/shared.lua'

server_script '@fsx_core/server/sdk.lua'
server_script '@fsx_lib/modules/ui/server.lua'
server_script '@fsx_lib/modules/base/shared.lua'
server_script '@fsx_lib/modules/base/server.lua'
server_script '@fsx_lib/modules/calls/server.lua'
server_script '@fsx_lib/modules/items/server.lua'
server_script 'server.lua'

client_script '@fsx_core/client/sdk.lua'
client_script '@fsx_core/client/lib.lua'
client_script '@fsx_lib/modules/base/shared.lua'
client_script '@fsx_lib/modules/base/client.lua'
client_script '@fsx_lib/modules/points/client.lua'
client_script 'client.lua'

files { 'settings.json', 'locales/en.json' }
```

The order matters: each module comes after the ones it uses. A module loaded too early stops with a message that names the missing file.

```lua
-- config.lua
Config = {
    stand = { x = -1336.0, y = -3044.0, z = 13.9 }, -- where the player stands
    price = 500, -- cents; the owner's setting replaces it
}
```

```json
{
  "label": "Snack stand",
  "groups": [
    { "label": "Prices", "settings": [
      { "key": "price", "type": "number", "integer": true, "min": 0, "max": 10000, "default": 500, "label": "A bottle of water, in cents" }
    ] }
  ]
}
```

That is `settings.json`. The owner can now change the price without touching your code: `setr fsx:my_snacks:price "250"`.

```lua
-- server.lua
FSXBase.offer('buy', function(src)
    if not FSXBase.near(src, Config.stand, 3.0) then return FSXBase.refuse(src, 'TOO_FAR') end
    local actor = FSX.actor(src)
    if not actor then return FSXBase.refuse(src, 'NOT_READY') end

    local price = Config.price
    if price > 0 then
        local paid, code = FSXCalls.call('money', 'charge', actor, { kind = 'bank', amount = tostring(price), reason = 'snacks.water' })
        if not paid then return FSXBase.refuse(src, code) end
    end

    local got, why = FSXItems.grant(actor, 'water', 1, 'snacks')
    if not got then
        -- No bottle: give the money back. After OUTCOME_UNKNOWN the bottle may have arrived.
        if price > 0 and why ~= 'OUTCOME_UNKNOWN' then
            FSXCalls.call('money', 'pay', actor, { kind = 'bank', amount = tostring(price), reason = 'snacks.refund' })
        end
        return FSXBase.refuse(src, why)
    end

    FSXBase.tell(src, 'bought', { amount = FSXBase.money(price) }, 'success')
    return { bought = true }
end, true)
```

```lua
-- client.lua
FSXPoints.key('E', 'Use the snack stand')

FSXPoints.add({
    coords = Config.stand,
    label = FSXBase.text('buy'),
    use = function() FSXBase.call('buy') end,
})
```

`locales/en.json` holds the texts. `notice.*` are for `FSXBase.tell`, `client.*` for `FSXBase.text` on the client:

```json
{
  "notice": { "bought": "You bought a bottle of water for {amount}." },
  "client": { "buy": "Buy a bottle of water" }
}
```

Refusals such as "You are too far away." need no text of your own. The library has them for every [code](troubleshooting.md#codes).

## Start it

1. Your core configuration needs an item with the ID `water`. The core's example configuration has one.
2. [Approve the package](installation.md#check-that-it-works) and restart the core:

   ```sh
   fsx-server resources sync --config fsx.toml --resources server-data/resources --apply --only my_snacks
   ```

3. Add `ensure my_snacks` after `ensure fsx_lib`.

## Tips

- Check distance, money, items and duty in `server.lua`.
- Use `offer(..., true)` for anything that pays, takes or gives. It allows one request at a time per player.
- If the player paid and did not get the item, give the money back.
- List only the grants your package uses.

## Where next

- A form, a menu or a progress bar: [Screens](ui.md)
- Routes, experience, pay and work vehicles: [Modules](modules.md)
- Your own page in the FSX look: [Style](style.md)
- An example job: [`fsx_example_courier`](../examples/fsx_example_courier)
