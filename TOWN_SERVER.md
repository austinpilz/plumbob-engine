# Share a town

[← Plumbob Engine](README.md)

A **town server** holds one neighborhood that several people play at once. Each player takes a household, plays it on their own computer, and their saves go back to the server. Everyone can chat.

- [What you need](#what-you-need)
- [Set it up](#set-it-up)
- [Join a server](#join-a-server)
- [Run it as a service](#run-it-as-a-service)
- [Let people in from outside](#let-people-in-from-outside)
- [Look after it](#look-after-it)
- [Settings](#settings)
- [If something goes wrong](#if-something-goes-wrong)
- [What can’t be done yet](#what-cant-be-done-yet)

## What you need

- **The server:** any Linux x64 computer. It doesn’t need The Sims 1, .NET or a screen.
- **Each player:** their own copy of The Sims 1 and a version of Plumbob Engine that has **Join Server**.
- **The same content for everyone:** the same engine version, expansions, enabled packs and files in `Downloads`. The server turns away anyone whose game is different and lists what to change. This matters: opening a lot without its custom objects and saving it would delete them.

## Set it up

1. In Plumbob, open the neighborhood you want to share, with every expansion you’ll play with installed. This adds the townies and strays that come with each expansion. **Do this even if you’ve played it before.**
2. Close Plumbob.
3. Unpack the server, then start it once and let it stop:

   ```sh
   unzip Plumbob-Town-Server-Linux-x64.zip
   cd plumbob-town-server
   ./SimsTownServer
   ```

   It creates `town-server.json` and tells you where to put the town.
4. Copy the neighborhood’s `UserData` folder into `data`, so that `data/UserData/Neighborhood.iff` exists. The folder is in `runtime/profiles/player` inside [Plumbob’s own folder](GUIDE.md#where-your-saves-are). The second neighborhood is `UserData2` and so on. Rename it to `UserData` when you copy it.
5. Open `town-server.json` and give your server a name. Your **join code** is in there too.
6. Start it again with `./SimsTownServer`. It’s ready when it says the town is open.
7. **Join first yourself.** The first player to join sets which expansions, packs and downloads everyone else needs.

The server works on its own copy, so your single-player neighborhood isn’t affected.

## Join a server

1. On the neighborhood screen, open **Choose Neighborhood** and select **Join Server**.
2. Enter the address, a name and the join code. The address can be `192.168.1.5`, `192.168.1.5:4850` or `https://sims.example.com`.
3. Click a household to play it. A name over a house means someone is playing there.
4. Save as usual. Going back to the neighborhood gives the household to whoever wants it next.

Press `T` to chat, `Enter` to send and `Esc` to close the chat. To leave, open **Choose Neighborhood** again.

Your own neighborhoods stay where they are. The server’s town is kept separately on your computer.

### If the connection drops

Keep playing and keep saving. Your household stays reserved for 10 minutes, and your saves are sent when the connection comes back. After that the household is free, but you can still come back and hand in your save as long as nobody else has taken it.

If someone has, or if the server can’t use your save for another reason, the game puts a copy in `runtime/town-recovery` and tells you. Drop that folder onto your own neighborhood screen to play it.

## Run it as a service

Put the server in `/opt/plumbob-town-server`, then create `/etc/systemd/system/plumbob-town.service`:

```ini
[Unit]
Description=Plumbob town server
After=network-online.target
Wants=network-online.target

[Service]
User=plumbob
WorkingDirectory=/opt/plumbob-town-server
ExecStart=/opt/plumbob-town-server/SimsTownServer
Restart=on-failure
TimeoutStopSec=30
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
ReadWritePaths=/opt/plumbob-town-server

[Install]
WantedBy=multi-user.target
```

```sh
sudo useradd --system --home-dir /opt/plumbob-town-server --shell /usr/sbin/nologin plumbob
sudo chown -R plumbob: /opt/plumbob-town-server
sudo systemctl enable --now plumbob-town
```

`GET /healthz` answers `200` while the server is up, with the version and the number of players. Stopping the service is safe at any time, and so is a power cut: each save is written completely or not at all.

## Let people in from outside

The server speaks plain HTTP on port 4850. On a home network that’s fine. For anyone else, put it behind a reverse proxy with HTTPS, because without it the join code can be read on the way.

The proxy has to pass WebSockets and allow large uploads. For Caddy, this is all it takes:

```
sims.example.com {
    reverse_proxy 127.0.0.1:4850
}
```

For nginx:

```nginx
location / {
    proxy_pass http://127.0.0.1:4850;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-For $remote_addr;
    client_max_body_size 128m;
    proxy_read_timeout 120s;
}
```

Then set `"listen": "127.0.0.1"` and `"trustedProxies": ["127.0.0.1"]`, or your proxy’s address if it’s on another computer. Without `trustedProxies`, one person guessing join codes would lock everyone out for a minute.

## Look after it

Type a command into the server’s own window, or send it to a running service:

```sh
cd /opt/plumbob-town-server && sudo -u plumbob ./SimsTownServer admin status
```

| Command | What it does |
| :-- | :-- |
| `status` | Shows who’s here and what they’re playing |
| `players` | Lists everyone who has ever joined |
| `say <text>` | Sends everyone a message |
| `kick <name>`, `ban <name>`, `unban <name>` | Removes a player, or keeps them out |
| `mute <name>`, `unmute <name>` | Hides a player’s messages |
| `forget <name>` | Frees a name, for someone who reinstalled and lost their login |
| `release <name>` | Frees the household a player has reserved |
| `backup`, `backups` | Makes or lists backups |
| `restore <backup>` | Puts the whole town back to a backup. Disconnects everyone |
| `content`, `content reset` | Shows what players need, or lets the next one to join decide again |
| `stop` | Shuts down safely |

A ban follows the player’s saved login. Someone who knows the join code can come back under a new name, so change the code as well.

**Backups** are made after a save, at most every 30 minutes, and the newest 24 are kept in `data/backups`. Each is a full copy of the town. Before a restore, the town as it stands is backed up too. For anything beyond the server’s own disk failing, copy the `data` folder somewhere else as well.

**To add or remove custom content or packs,** have everyone make the same change, run `content reset`, and join first yourself.

**To update,** stop the server, replace the program but keep `town-server.json` and `data`, and start it again. Everyone needs the matching version of the game. If the update changed the packs that come with it, run `content reset` too.

## Settings

All of these go in `town-server.json`. Restart the server after changing it.

| Setting | Default | Meaning |
| :-- | :-- | :-- |
| `name` | `Plumbob Town` | Shown to players |
| `joinCode` | random | Everyone needs it, every time they join |
| `listen`, `port` | `0.0.0.0`, `4850` | Where to accept connections |
| `dataFolder` | `data` | Town, saves in progress and backups |
| `maxPlayers` | `16` | Players at once |
| `reconnectMinutes` | `10` | How long a household is held after a lost connection |
| `cheats` | `false` | Whether players can use cheats |
| `backupMinutes`, `backupsKept` | `30`, `24` | How often to back up, and how many to keep |
| `trustedProxies` | none | Addresses of your reverse proxies |

## If something goes wrong

| Problem | What to do |
| :-- | :-- |
| “Couldn’t reach the server” | Open `http://<address>:4850/healthz` in a browser on the same computer. If that fails, check the address, port and firewall. |
| “Your game doesn’t match the server’s” | Make the changes in the list. If the server is the one that’s wrong, run `content reset` and join first with the right content. |
| “Someone else on this server is called …” after reinstalling | Run `forget <name>` on the server. |
| “… belongs to a household someone else is playing” | A Sim married or moved between two households in use. The save goes through by itself when the other player is done. |
| A house has a name over it but nobody’s playing | They lost their connection. Wait, or run `release <name>`. |
| Something is broken in the town | `backups`, then `restore <backup>`. |

## What can’t be done yet

- Visiting a lot while its owner is playing it. Visits to households nobody is playing work as usual.
- Creating, moving, evicting or merging families, and editing lots nobody lives on. Stop the server, do it in Plumbob, and copy the town back.
- Changing the zoning or loading older saves while connected.

What packs remember about a town, such as the season or a Sim’s age, is kept separately for each household. Each one plays at its own pace, so there’s no single calendar.

## For developers

| Folder | Contents |
| :-- | :-- |
| `native/SimsTownProtocol` | Messages and file bundles that both sides share |
| `native/SimsTownServer` | The server. `Merging/TownMerge.cs` explains how two saves become one town |
| `native/SimsSDL/Online` | The client: connection, sync, join window and chat |
| `native/SimsEngine.Tests/Online` | Tests, including cut connections and a killed server |

`tools/package_town_server.sh` builds the server archive.
