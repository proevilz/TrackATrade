![An emerald trade ledger on a market stall beside a stack of coins](docs/assets/banner.jpg)

# TrackATrade

Keep a daily log of who you traded with and the money and items exchanged. Open it from the minimap or type `/trackatrade`.

![Six completed trades with a daily total of 11g 55s](docs/assets/daily-log.png)

## Trade history

Each completed trade shows the time, the other player’s name, and the money exchanged. Outgoing amounts have a minus sign. When both players offer money, the received amount appears first. Daily totals use the same format.

Square item icons appear beside the player’s name. Stacks show their quantity above one. Hover an icon for its item tooltip, trade direction and quantity. Shift-click to link it in an open chat box. If the row fills up, click **›** to cycle through its items. Earlier records retain the incoming cash originally captured. History is saved separately for each character.

- Use the arrows to browse earlier days. The total at the bottom updates as you go.
- Right-click a trade to whisper the player, copy their name, or delete the entry.
- Click the lock to move the window by its title bar or resize it from the bottom-right corner.

![The day selector, right-click menu, and daily total](docs/assets/trade-actions.png)

## Settings and export

Click the cog or type `/trackatrade settings`. Choose **Copy day CSV** or **Copy all CSV** to paste trades into a spreadsheet. Each row includes the time in UTC, the player’s name, received and given amounts in copper, and items and quantities for each side. If a copy window opens, press **Ctrl+C** or **Cmd+C**.

You can also clear one day, clear this character’s history, or reset the window layout. The older `/tradetracker` command still works.

![Settings for copying trades as CSV and clearing saved trades](docs/assets/settings-export.png)
