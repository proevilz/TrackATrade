# TrackATrade

TrackATrade keeps a daily log of completed player trades. Each row shows the time, the other player and the money you received. Item-only trades appear as 0c. History and window settings are saved per character.

- Click the minimap icon or type `/trackatrade` to toggle the log.
- Use the arrows to browse days. The footer shows the total for the selected day.
- Right-click a trade to whisper the player, copy their name or delete the entry.
- Unlock the window to move it by its header or resize it from the bottom-right corner.
- Click the cog or type `/trackatrade settings` to clear a day, clear the character's history or reset the window layout.

The earlier `/tradetracker` command also works.

In settings, **Copy day CSV** and **Copy all CSV** copy the selected data to the clipboard. If the client limits clipboard access, press Cmd+C or Ctrl+C in the selected export field. Each row contains a UTC timestamp, the trade partner and the amount received in copper (10,000 copper = 1 gold).
