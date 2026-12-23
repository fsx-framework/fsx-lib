-- SPDX-License-Identifier: Apache-2.0
-- fsx_example_courier: a small delivery job that shows how a package uses
-- fsx_lib. Take a van against a deposit, drive to the stops, get paid, and
-- bring the van back.
fx_version 'cerulean'
game 'gta5'

version '0.1.0'
fsx_sdk '>=1.0.0 <2.0.0'
description 'Example for fsx_lib: a courier job'

-- What this package may do, approved by the server owner. The library code
-- it loads uses these rights.
fsx_requires { 'identity', 'economy' }
fsx_grants { 'profile.read', 'money.pay', 'money.charge', 'data.read', 'data.write', 'operation.read', 'operation.resolve' }
fsx_budgets { 'pay_per_call=100000', 'pay_per_hour=2000000' }
dependency 'fsx_lib'

shared_script 'config.lua'

server_script '@fsx_core/server/sdk.lua'
server_script '@fsx_lib/modules/ui/server.lua'
server_script '@fsx_lib/modules/base/shared.lua'
server_script '@fsx_lib/modules/base/server.lua'
server_script '@fsx_lib/modules/calls/server.lua'
server_script '@fsx_lib/modules/levels/server.lua'
server_script '@fsx_lib/modules/pay/server.lua'
server_script '@fsx_lib/modules/workvehicles/server.lua'
server_script '@fsx_lib/modules/routes/server.lua'
server_script 'server.lua'

client_script '@fsx_core/client/sdk.lua'
client_script '@fsx_core/client/lib.lua'
client_script '@fsx_lib/modules/base/shared.lua'
client_script '@fsx_lib/modules/base/client.lua'
client_script '@fsx_lib/modules/points/client.lua'
client_script '@fsx_lib/modules/routes/client.lua'
client_script 'client.lua'

files { 'locales/en.json' }
