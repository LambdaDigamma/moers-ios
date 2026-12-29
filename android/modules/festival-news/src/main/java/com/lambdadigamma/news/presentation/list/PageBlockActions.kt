package com.lambdadigamma.news.presentation.list

import androidx.compose.runtime.Immutable
import com.lambdadigamma.news.domain.BannerTarget
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsPost

/** Where the blocks of a page lead: a post, a web address or another page. */
@Immutable
data class PageBlockActions(
    val onShowPost: (Int) -> Unit,
    val onOpenUrl: (String) -> Unit,
    val onShowPage: (id: String, title: String) -> Unit,
) {
    /** Instagram posts open on Instagram, other posts in the app. */
    fun openPost(post: NewsPost) {
        if (post.kind == NewsKind.Instagram) {
            onOpenUrl(post.url)
        } else {
            onShowPost(post.id)
        }
    }

    fun open(target: BannerTarget) {
        when (target) {
            is BannerTarget.Url -> onOpenUrl(target.url)
            is BannerTarget.Post -> openPost(target.post)
            is BannerTarget.Page -> onShowPage(target.id, target.title)
        }
    }
}
