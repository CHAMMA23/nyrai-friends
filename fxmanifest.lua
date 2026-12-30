fx_version 'cerulean'
game 'gta5'

name 'friends'
description 'NYRA-I friends'
version '1.0.0'

dependencies {
    'ox_lib',
    'core',
}

shared_scripts {
    '@ox_lib/init.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

client_scripts {
    '@core/client/init.lua',
    'client/friends.lua',
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'
