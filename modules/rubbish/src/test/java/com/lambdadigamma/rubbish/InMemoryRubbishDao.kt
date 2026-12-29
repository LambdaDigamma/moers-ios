package com.lambdadigamma.rubbish

import kotlinx.coroutines.flow.MutableStateFlow

internal class InMemoryRubbishDao : RubbishDao() {
    val streets = MutableStateFlow<List<RubbishCollectionStreet>>(emptyList())
    val pickups = MutableStateFlow<List<RubbishCollectionItem>>(emptyList())

    override fun observeStreets() = streets
    override suspend fun deleteStreets() { streets.value = emptyList() }
    override suspend fun insertStreets(streets: List<RubbishCollectionStreet>) {
        this.streets.value = (this.streets.value + streets).associateBy { it.id }.values.toList()
    }

    override fun observeCollectionItems() = pickups
    override suspend fun collectionItems() = pickups.value
    override suspend fun insertCollectionItems(items: List<RubbishCollectionItem>) { pickups.value += items }
    override suspend fun deleteAllCollectionItems() { pickups.value = emptyList() }
}
