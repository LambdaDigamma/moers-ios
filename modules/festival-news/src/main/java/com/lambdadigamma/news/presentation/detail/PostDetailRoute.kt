package com.lambdadigamma.news.presentation.detail

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle

@Composable
fun PostDetailRoute(
    postId: Int,
    onBack: () -> Unit
) {
    val viewModel: PostDetailViewModel = hiltViewModel<PostDetailViewModel, PostDetailViewModel.Factory>(
        creationCallback = { factory ->
            factory.create(postId)
        },
    )

    val uiState by viewModel.uiState.collectAsStateWithLifecycle()

    PostDetailScreen(
        uiState = uiState,
        onBack = onBack,
        onRetry = { viewModel.acceptIntent(PostDetailIntent.Retry) },
    )

}
