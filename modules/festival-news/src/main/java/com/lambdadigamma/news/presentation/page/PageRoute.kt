package com.lambdadigamma.news.presentation.page

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle

/** A page a banner leads to; [title] shows in the top bar until the page has loaded. */
@Composable
fun PageRoute(
    pageId: String,
    title: String,
    onBack: () -> Unit,
    onShowPost: (Int) -> Unit,
    onShowUrl: (String) -> Unit,
    onShowPage: (id: String, title: String) -> Unit,
) {
    val viewModel: PageViewModel = hiltViewModel<PageViewModel, PageViewModel.Factory>(
        creationCallback = { factory -> factory.create(pageId) },
    )

    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    PageScreen(
        uiState = uiState,
        title = title,
        onBack = onBack,
        onRefresh = { viewModel.acceptIntent(PageIntent.Refresh) },
        onShowPost = onShowPost,
        onShowUrl = onShowUrl,
        onShowPage = onShowPage,
    )
}
