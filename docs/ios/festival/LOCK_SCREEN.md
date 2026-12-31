# Festival Lock Screen widgets

In the Lock Screen editor, select **moers festival**. Both **Upcoming** and **Favorites** support the inline, rectangular and circular layouts. Upcoming uses the venue filter for that widget. Favorites uses the events saved in the app.

| Layout | During a live event | Before the next event |
| --- | --- | --- |
| Inline | Live status and event name | Start and event name |
| Rectangular | Live status, venue and event name | Start, venue and event name |
| Circular | Number of live events | Start time today or date for a later day |

The widget omits the time for a date-only event. It omits both date and time if the programme hides the schedule. Tap a widget to open the first live event or the next event. If the list is empty, the tap opens the corresponding overview.

Use the accessory previews in [UpcomingWidget](../../../ios/moers%20festival/Widgets/Upcoming/UpcomingWidget.swift) and [FavoritesWidget](../../../ios/moers%20festival/Widgets/Favorites/FavoritesWidget.swift) to check long names, live events and empty lists. On a device, change a favorite in the app and check the Favorites widget after its timeline reloads.
