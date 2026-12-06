package com.lambdadigamma.news.presentation.list

import android.content.res.Configuration
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.lambdadigamma.core.refresh.RefreshFailureMessageFormatter
import com.lambdadigamma.core.ui.ThemedPreview
import com.lambdadigamma.core.ui.TopBar
import com.lambdadigamma.news.R
import com.lambdadigamma.news.domain.BannerTarget
import com.lambdadigamma.news.domain.NewsKind
import com.lambdadigamma.news.domain.NewsLayout
import com.lambdadigamma.news.domain.NewsLink
import com.lambdadigamma.news.domain.NewsPost
import com.lambdadigamma.news.domain.NewsSection
import com.lambdadigamma.news.domain.PageBlock
import com.lambdadigamma.news.domain.hasContent
import com.lambdadigamma.pages.content.Picture
import com.lambdadigamma.pages.content.RichText
import com.lambdadigamma.pages.content.VideoClip
import java.util.Date

@Composable
fun NewsScreen(
    uiState: NewsListUiState,
    onIntent: (NewsListIntent) -> Unit,
    snackbarHostState: SnackbarHostState,
) {
    Scaffold(
        topBar = {
            TopBar(title = stringResource(R.string.news_list_title))
        },
        snackbarHost = {
            SnackbarHost(hostState = snackbarHostState)
        },
    ) { paddingValues ->

        PullToRefreshBox(
            isRefreshing = uiState.isRefreshing,
            onRefresh = { onIntent(NewsListIntent.RefreshNews(force = true)) },
            modifier = Modifier
                .padding(top = paddingValues.calculateTopPadding())
                .fillMaxSize()
        ) {
            when {
                uiState.blocks.hasContent -> {
                    PageBlockList(
                        blocks = uiState.blocks,
                        onShowPost = { id -> onIntent(NewsListIntent.ShowPost(id)) },
                        onOpenUrl = { url -> onIntent(NewsListIntent.OpenExternalPost(url)) },
                        onShowPage = { id, title -> onIntent(NewsListIntent.ShowPage(id, title)) },
                        bottomPadding = paddingValues.calculateBottomPadding(),
                    )
                }
                uiState.isLoading || uiState.isRefreshing -> {
                    NewsLoadingState()
                }
                uiState.isError != null -> {
                    NewsErrorState(
                        throwable = uiState.isError,
                        onRetry = { onIntent(NewsListIntent.RefreshNews(force = true)) },
                    )
                }
                else -> {
                    NewsEmptyState(
                        onRetry = { onIntent(NewsListIntent.RefreshNews(force = true)) },
                    )
                }
            }
        }
    }
}

/**
 * The blocks of a page in order, each with its id in the keys of its items. Instagram posts
 * open on Instagram, other posts in the app.
 */
@Composable
internal fun PageBlockList(
    blocks: List<PageBlock>,
    onShowPost: (Int) -> Unit,
    onOpenUrl: (String) -> Unit,
    onShowPage: (id: String, title: String) -> Unit,
    bottomPadding: Dp,
    modifier: Modifier = Modifier,
) {
    val onPostClick: (NewsPost) -> Unit = { post ->
        if (post.kind == NewsKind.Instagram) {
            onOpenUrl(post.url)
        } else {
            onShowPost(post.id)
        }
    }

    BoxWithConstraints(modifier = modifier.fillMaxSize()) {
        val margin = NewsFeedLayout.margin(maxWidth)
        val contentWidth = maxWidth - margin * 2
        val gridColumns = NewsFeedLayout.gridColumns(contentWidth)
        val visibleBlocks = blocks.filter { it.hasContent }

        LazyColumn(
            modifier = Modifier.fillMaxSize(),
            contentPadding = PaddingValues(top = 16.dp, bottom = bottomPadding + 16.dp),
        ) {
            visibleBlocks.forEachIndexed { index, block ->
                if (index > 0) {
                    item(key = "spacing/${block.id}") {
                        Spacer(modifier = Modifier.height(NewsFeedLayout.sectionSpacing))
                    }
                }
                when (block) {
                    is PageBlock.Section -> {
                        val section = block.section
                        if (section.title != null || section.link != null) {
                            item(key = "header/${section.id}") {
                                NewsSectionHeader(
                                    section = section,
                                    onOpenUrl = onOpenUrl,
                                    modifier = Modifier.padding(horizontal = margin).padding(bottom = 8.dp),
                                )
                            }
                        }
                        newsSection(
                            section = section,
                            margin = margin,
                            contentWidth = contentWidth,
                            gridColumns = gridColumns,
                            onPostClick = onPostClick,
                        )
                    }

                    is PageBlock.Text -> item(key = "block/${block.id}") {
                        NewsTextBlock(block = block, modifier = Modifier.padding(horizontal = margin))
                    }

                    is PageBlock.Banner -> item(key = "block/${block.id}") {
                        NewsBanner(
                            block = block,
                            onClick = when (val target = block.target) {
                                is BannerTarget.Url -> {
                                    { onOpenUrl(target.url) }
                                }
                                is BannerTarget.Post -> {
                                    { onPostClick(target.post) }
                                }
                                is BannerTarget.Page -> {
                                    { onShowPage(target.id, target.title) }
                                }
                                null -> null
                            },
                            modifier = Modifier.padding(horizontal = margin),
                        )
                    }
                }
            }
        }
    }
}

/** The posts of [section], drawn in its layout. */
private fun LazyListScope.newsSection(
    section: NewsSection,
    margin: Dp,
    contentWidth: Dp,
    gridColumns: Int,
    onPostClick: (NewsPost) -> Unit,
) {
    when (section.layout) {
        NewsLayout.Hero -> item(key = "block/${section.id}") {
            NewsStoryPager(
                posts = section.posts,
                margin = margin,
                contentWidth = contentWidth,
                onPostClick = onPostClick,
            )
        }

        NewsLayout.Videos -> item(key = "block/${section.id}") {
            NewsClipRow(posts = section.posts, margin = margin, onPostClick = onPostClick)
        }

        NewsLayout.List -> itemsIndexed(
            items = section.posts,
            key = { _, post -> "post/${section.id}/${post.id}" },
        ) { index, post ->
            NewsPostRow(
                post = post,
                showsDivider = index < section.posts.lastIndex,
                onClick = { onPostClick(post) },
                modifier = Modifier.padding(horizontal = margin),
            )
        }

        NewsLayout.Grid -> {
            val rows = section.posts.chunked(gridColumns)
            itemsIndexed(
                items = rows,
                key = { _, row -> "row/${section.id}/${row.first().id}" },
            ) { index, row ->
                NewsTileRow(
                    posts = row,
                    columns = gridColumns,
                    onPostClick = onPostClick,
                    modifier = Modifier
                        .padding(horizontal = margin)
                        .padding(bottom = if (index < rows.lastIndex) NewsFeedLayout.tileSpacing else 0.dp),
                )
            }
        }
    }
}

@Composable
private fun NewsSectionHeader(
    section: NewsSection,
    onOpenUrl: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Text(
            text = section.title.orEmpty(),
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.weight(1f),
        )
        section.link?.let { link ->
            TextButton(onClick = { onOpenUrl(link.url) }) {
                Text(text = link.title)
            }
        }
    }
}

@Composable
internal fun NewsLoadingState() {
    Box(
        modifier = Modifier.fillMaxSize(),
        contentAlignment = Alignment.Center,
    ) {
        CircularProgressIndicator()
    }
}

@Composable
private fun NewsErrorState(
    throwable: Throwable,
    onRetry: () -> Unit,
) {
    val context = LocalContext.current

    NewsMessageState(
        title = stringResource(R.string.news_load_error),
        message = RefreshFailureMessageFormatter.format(
            context = context,
            throwable = throwable,
        ),
        onRetry = onRetry,
    )
}

@Composable
private fun NewsEmptyState(
    onRetry: () -> Unit,
) {
    NewsMessageState(
        title = stringResource(R.string.news_empty),
        message = stringResource(R.string.news_empty_hint),
        onRetry = onRetry,
    )
}

@Composable
internal fun NewsMessageState(
    title: String,
    message: String,
    onRetry: () -> Unit,
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(
            text = title,
            style = MaterialTheme.typography.titleMedium,
            textAlign = TextAlign.Center,
        )
        Spacer(modifier = Modifier.height(8.dp))
        Text(
            text = message,
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        Spacer(modifier = Modifier.height(16.dp))
        Button(onClick = onRetry) {
            Text(text = stringResource(R.string.news_retry))
        }
    }
}

@Preview(name = "Light", heightDp = 1600)
@Preview(name = "Dark", heightDp = 1600, uiMode = Configuration.UI_MODE_NIGHT_YES)
@Preview(name = "Large font", heightDp = 1600, fontScale = 1.5f)
@Composable
private fun NewsScreenPreview() {
    val posts = (1..5).map { id ->
        NewsPost(
            id = id,
            kind = if (id % 2 == 0) NewsKind.Instagram else NewsKind.Video,
            title = "Saturday on the stage of enni.eventhalle: post $id",
            summary = null,
            publishedAt = Date(),
            image = null,
            video = VideoClip(url = "https://example.org/$id.m3u8", durationSeconds = 34.0),
            url = "https://www.instagram.com/p/example$id",
        )
    }
    val sections = listOf(NewsLayout.Hero, NewsLayout.Videos, NewsLayout.List, NewsLayout.Grid).map { layout ->
        PageBlock.Section(
            NewsSection(
                id = layout.name,
                layout = layout,
                title = layout.name,
                posts = posts,
                link = NewsLink(title = "@moersfestival", url = "https://www.instagram.com/moersfestival").takeIf {
                    layout == NewsLayout.Grid
                },
            ),
        )
    }
    val text = PageBlock.Text(
        id = "welcome",
        heading = "Willkommen",
        text = RichText(
            type = "doc",
            content = listOf(
                RichText(type = "paragraph", content = listOf(RichText(type = "text", text = "Alles Neue vom Festival."))),
            ),
        ),
    )
    val banner = PageBlock.Banner(
        id = "arrival",
        picture = Picture(url = "https://example.org/banner.jpg", width = 1600, height = 900),
        title = "Anreise",
        subtitle = "Wie du zum Festival kommst",
        target = BannerTarget.Page(id = "arrival", title = "Anreise"),
    )
    ThemedPreview(darkTheme = isSystemInDarkTheme()) {
        NewsScreen(
            uiState = NewsListUiState(blocks = listOf(text, banner) + sections),
            onIntent = {},
            snackbarHostState = remember { SnackbarHostState() },
        )
    }
}
