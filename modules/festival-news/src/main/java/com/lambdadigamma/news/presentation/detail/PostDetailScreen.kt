package com.lambdadigamma.news.presentation.detail

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.lambdadigamma.core.refresh.RefreshFailureMessageFormatter
import com.lambdadigamma.core.ui.NavigationBackButton
import com.lambdadigamma.news.R
import com.lambdadigamma.news.domain.NewsArticle
import com.lambdadigamma.pages.content.BodyRenderer
import com.lambdadigamma.pages.content.PictureView

@Composable
fun PostDetailScreen(
    uiState: PostDetailUiState,
    onBack: () -> Unit = {},
    onRetry: () -> Unit = {},
) {
    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(text = uiState.article?.post?.title.orEmpty(), maxLines = 1) },
                navigationIcon = { NavigationBackButton(onBack = onBack) },
            )
        },
    ) { padding ->
        val article = uiState.article
        val error = uiState.isError
        when {
            article != null -> NativePostPage(article = article, isLoadingBody = uiState.isLoading, modifier = Modifier.padding(padding))
            error != null -> PostMessage(
                title = stringResource(R.string.news_load_error),
                message = RefreshFailureMessageFormatter.format(context = LocalContext.current, throwable = error),
                onRetry = onRetry,
                modifier = Modifier.padding(padding),
            )
            uiState.isNotFound -> PostMessage(
                title = stringResource(R.string.news_post_not_found),
                message = null,
                onRetry = onRetry,
                modifier = Modifier.padding(padding),
            )
            else -> Box(Modifier.padding(padding).fillMaxSize(), contentAlignment = Alignment.Center) {
                CircularProgressIndicator()
            }
        }
    }
}

@Composable
private fun PostMessage(
    title: String,
    message: String?,
    onRetry: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Box(modifier.fillMaxSize().padding(24.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(text = title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
            message?.let { Text(text = it, style = MaterialTheme.typography.bodyMedium, textAlign = TextAlign.Center) }
            Button(onClick = onRetry, modifier = Modifier.padding(top = 8.dp)) {
                Text(text = stringResource(R.string.news_retry))
            }
        }
    }
}

@Composable
private fun NativePostPage(
    article: NewsArticle,
    isLoadingBody: Boolean,
    modifier: Modifier = Modifier,
) {
    Column(
        modifier = modifier.verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        article.post.image?.let { picture ->
            PictureView(picture = picture, modifier = Modifier.fillMaxWidth())
        }
        Text(
            text = article.post.title,
            style = MaterialTheme.typography.headlineSmall,
            modifier = Modifier.padding(horizontal = 16.dp),
        )
        val body = article.body
        if (body != null) {
            BodyRenderer(body = body, modifier = Modifier.padding(bottom = 16.dp))
        } else if (isLoadingBody) {
            CircularProgressIndicator(modifier = Modifier.align(Alignment.CenterHorizontally))
        } else {
            article.post.summary?.let { summary ->
                Text(text = summary, modifier = Modifier.padding(horizontal = 16.dp))
            }
        }
    }
}
