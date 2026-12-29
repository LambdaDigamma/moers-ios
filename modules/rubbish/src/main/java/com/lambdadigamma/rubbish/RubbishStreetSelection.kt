package com.lambdadigamma.rubbish

import com.lambdadigamma.rubbish.settings.RubbishSettings
import com.lambdadigamma.rubbish.settings.RubbishSettings.RubbishCollectionStreet as SavedStreet

internal val RubbishSettings.activeStreet: SavedStreet?
    get() = rubbishCollectionStreet.takeIf { hasRubbishCollectionStreet() && it.id > 0 && !streetNeedsConfirmation }

val SavedStreet.displayName: String get() = "$name $streetAddition".trim()

internal fun RubbishCollectionStreet.toSavedStreet(): SavedStreet = SavedStreet.newBuilder()
    .setId(id.toLong())
    .setName(name)
    .setStreetAddition(streetAddition.orEmpty())
    .setYear(year)
    .setResidualWasteTour(residualWasteTour)
    .setOrganicWasteTour(organicWasteTour)
    .setPaperWasteTour(paperWasteTour)
    .setPlasticWasteTour(plasticWasteTour)
    .setCuttingsWasteTour(cuttingsWasteTour)
    .apply { this@toSavedStreet.sweeperDay?.let { setSweeperDay(it) } }
    .build()

/** Tours can change each year. Only an unchanged ID and address identify the same selection. */
internal fun SavedStreet.resolve(
    register: List<RubbishCollectionStreet>,
    previous: RubbishCollectionStreet? = null,
): RubbishCollectionStreet? {
    val candidate = register.singleOrNull { it.id.toLong() == id } ?: return null
    if (candidate.name != name) return null

    // Older versions saved only the ID and name. Recover the previous range before replacing Room.
    val oldRange = when {
        year > 0 || streetAddition.isNotBlank() -> streetAddition
        previous != null && previous.id.toLong() == id && previous.name == name -> previous.streetAddition.orEmpty()
        candidate.streetAddition.isNullOrBlank() && register.count { it.name == name } == 1 -> ""
        else -> return null
    }
    return candidate.takeIf { it.streetAddition.orEmpty().trim() == oldRange.trim() }
}
