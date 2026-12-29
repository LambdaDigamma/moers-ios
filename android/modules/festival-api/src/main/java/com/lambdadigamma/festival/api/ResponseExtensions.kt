package com.lambdadigamma.festival.api

import retrofit2.HttpException
import retrofit2.Response

/** The decoded body of a successful response; throws [HttpException] for any other status. */
fun <T : Any> Response<T>.requireBody(): T {
    if (!isSuccessful) {
        throw HttpException(this)
    }
    return body() ?: throw HttpException(this)
}
