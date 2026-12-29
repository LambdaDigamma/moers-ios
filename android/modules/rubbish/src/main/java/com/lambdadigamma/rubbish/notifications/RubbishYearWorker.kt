package com.lambdadigamma.rubbish.notifications

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.lambdadigamma.rubbish.RubbishRepositoryEntryPoint
import dagger.hilt.android.EntryPointAccessors

class RubbishYearWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val repository = EntryPointAccessors.fromApplication(applicationContext, RubbishRepositoryEntryPoint::class.java)
            .rubbishRepository()
        return if (repository.refreshPickups().isSuccess) Result.success() else Result.retry()
    }
}
