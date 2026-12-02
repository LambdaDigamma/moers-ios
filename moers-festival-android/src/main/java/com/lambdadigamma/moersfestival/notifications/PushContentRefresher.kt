package com.lambdadigamma.moersfestival.notifications

import javax.inject.Inject

/** Content a push can name in `refresh_content`, revalidated with the server when it arrives. */
enum class PushRefreshContent(val key: String) {
    Events("events"),
    Maps("maps");

    companion object {
        fun fromKey(key: String?): PushRefreshContent? = entries.firstOrNull { it.key == key }
    }
}

/** Runs the forced refresh of [PushRefreshContent] outside the FCM callback. */
fun interface PushRefreshScheduler {
    fun schedule(content: PushRefreshContent)
}

/** Schedules the refresh of what a push names in `refresh_content`. */
class PushContentRefresher @Inject constructor(
    private val scheduler: PushRefreshScheduler,
) {

    /** The scheduled content, or null when [refreshContent] names nothing the app refreshes. */
    fun refresh(refreshContent: String?): PushRefreshContent? =
        PushRefreshContent.fromKey(refreshContent)?.also(scheduler::schedule)
}
