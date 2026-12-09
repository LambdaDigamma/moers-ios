package com.lambdadigamma.map.domain.usecase

/** Refreshes the map layers ([force]: revalidate fresh cached responses with the server). */
fun interface RefreshFestivalMapUseCase : suspend (Boolean) -> Result<Unit>
