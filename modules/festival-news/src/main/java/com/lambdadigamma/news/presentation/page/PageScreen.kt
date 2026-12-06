package com.lambdadigamma.news.presentation.page

import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextOverflow
import com.lambdadigamma.core.refresh.RefreshFailureMessageFormatter
import com.lambdadigamma.core.ui.NavigationBackButton
import com.lambdadigamma.news.R
import com.lambdadigamma.news.domain.hasContent
import com.lambdadigamma.news.presentation.list.NewsLoadingState
import com.lambdadigamma.news.presentation.list.NewsMessageState
import com.lambdadigamma.news.presentation.list.PageBlockList

/** A page's blocks under its title, drawn as on the news tab. */
@Composable
fun PageScreen(
    uiState: PageUiState,
    title: String,
    onBack: () -> Unit,
    onRefresh: () -> Unit,
    onShowPost: (Int) -> Unit,
    onShowUrl: (String) -> Unit,
    onShowPage: (id: String, title: String) -> Unit,
) {
    val context = LocalContext.current
    val snackbarHostState = remember { SnackbarHostState() }
    val page = uiState.page
    val error = uiState.error

    if (page != null && error != null) {
        LaunchedEffect(error) {
            snackbarHostState.showSnackbar(RefreshFailureMessageFormatter.format(context = context, throwable = error))
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = page?.title ?: title, maxLines = 1, overflow = TextOverflow.Ellipsis) },
                navigationIcon = { NavigationBackButton(onBack = onBack) },
            )
        },
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
    ) { paddingValues ->
        PullToRefreshBox(
            isRefreshing = uiState.isRefreshing,
            onRefresh = onRefresh,
            modifier = Modifier
                .padding(top = paddingValues.calculateTopPadding())
                .fillMaxSize(),
        ) {
            when {
                page != null && page.blocks.hasContent -> PageBlockList(
                    blocks = page.blocks,
                    onShowPost = onShowPost,
                    onOpenUrl = onShowUrl,
                    onShowPage = onShowPage,
                    bottomPadding = paddingValues.calculateBottomPadding(),
                )
                uiState.isLoading -> NewsLoadingState()
                page == null && error != null -> NewsMessageState(
                    title = stringResource(R.string.news_page_load_error),
                    message = RefreshFailureMessageFormatter.format(context = context, throwable = error),
                    onRetry = onRefresh,
                )
                else -> NewsMessageState(
                    title = stringResource(R.string.news_page_empty),
                    message = stringResource(R.string.news_page_empty_hint),
                    onRetry = onRefresh,
                )
            }
        }
    }
}
