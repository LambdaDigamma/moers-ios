package com.lambdadigamma.rubbish

import dagger.hilt.EntryPoint
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent

@EntryPoint
@InstallIn(SingletonComponent::class)
interface RubbishRepositoryEntryPoint {
    fun rubbishRepository(): RubbishRepository
}
