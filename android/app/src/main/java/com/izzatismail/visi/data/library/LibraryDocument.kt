package com.izzatismail.visi.data.library

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.builtins.nullable
import kotlinx.serialization.builtins.serializer
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonPrimitive

// library.json exactly as DATA-FORMAT.md writes it. A property with `?` may be absent; all others are required.
// `null` is refused everywhere.

/** What is read first, so a newer format is reported as newer whatever else it holds. */
@Serializable
internal data class HeaderDocument(
    val format: String,
    @Serializable(with = WholeNumberSerializer::class) val version: Long,
)

@Serializable
internal data class LibraryDocument(
    val format: String,
    @Serializable(with = WholeNumberSerializer::class) val version: Long,
    @Serializable(with = WholeNumberSerializer::class) val firstYear: Long,
    val settings: SettingsDocument,
    val months: List<MonthDocument>,
)

@Serializable
internal data class SettingsDocument(
    val reminders: RemindersDocument,
    @Serializable(with = TrueOrFalseSerializer::class) val widgetHidden: Boolean,
)

@Serializable
internal data class RemindersDocument(
    @Serializable(with = TrueOrFalseSerializer::class) val midMonth: Boolean,
    @Serializable(with = TrueOrFalseSerializer::class) val monthEnd: Boolean,
    @Serializable(with = TrueOrFalseSerializer::class) val firstNudge: Boolean,
    val time: String,
)

@Serializable
internal data class MonthDocument(
    val month: String,
    @Serializable(with = OptionalGoalSerializer::class) val goal: GoalDocument? = null,
    val layout: LayoutName,
    val photos: List<PhotoDocument>,
    val picks: PicksDocument,
    val notes: List<NoteDocument>,
)

@Serializable
internal data class GoalDocument(
    val text: String,
    @Serializable(with = OptionalCategorySerializer::class) val category: CategoryName? = null,
    @Serializable(with = OptionalResultSerializer::class) val result: ResultName? = null,
) {
    // Prints nothing of the user's (PRI-3).
    override fun toString(): String = "GoalDocument"
}

@Serializable
internal enum class CategoryName {
    @SerialName("health")
    HEALTH,

    @SerialName("career")
    CAREER,

    @SerialName("money")
    MONEY,

    @SerialName("family")
    FAMILY,

    @SerialName("learning")
    LEARNING,

    @SerialName("travel")
    TRAVEL,

    @SerialName("personal")
    PERSONAL,

    @SerialName("other")
    OTHER,
}

@Serializable
internal enum class ResultName {
    @SerialName("achieved")
    ACHIEVED,

    @SerialName("partly")
    PARTLY,

    @SerialName("notYet")
    NOT_YET,
}

@Serializable
internal enum class LayoutName {
    @SerialName("single")
    SINGLE,

    @SerialName("grid2")
    GRID2,

    @SerialName("grid3")
    GRID3,
}

@Serializable
internal data class PhotoDocument(
    val id: String,
    val file: String,
    @Serializable(with = WholeNumberSerializer::class) val width: Long,
    @Serializable(with = WholeNumberSerializer::class) val height: Long,
    val crop: CropDocument,
)

@Serializable
internal data class CropDocument(
    @Serializable(with = NumberSerializer::class) val x: Double,
    @Serializable(with = NumberSerializer::class) val y: Double,
    @Serializable(with = NumberSerializer::class) val zoom: Double,
)

@Serializable
internal data class PicksDocument(
    // Absent when nothing is picked for the single view.
    @Serializable(with = OptionalTextSerializer::class) val single: String? = null,
    val grid2: List<String>,
    val grid3: List<String>,
)

@Serializable
internal data class NoteDocument(
    val id: String,
    val date: String,
    val text: String,
    val created: String,
) {
    override fun toString(): String = "NoteDocument"
}

// A `?` type also accepts `null`. These let a property be absent and refuse `null`. An absent one never reaches them,
// and with explicitNulls off a missing value is left out when writing.

internal open class OptionalSerializer<T : Any>(
    private val present: KSerializer<T>,
) : KSerializer<T?> {
    // Nullable, so that a `null` in the file is handed to deserialize.
    override val descriptor: SerialDescriptor = present.nullable.descriptor

    override fun deserialize(decoder: Decoder): T? {
        require(decoder.decodeNotNullMark()) { "Null" }
        return decoder.decodeSerializableValue(present)
    }

    override fun serialize(
        encoder: Encoder,
        value: T?,
    ) = encoder.encodeSerializableValue(present, requireNotNull(value))
}

internal object OptionalGoalSerializer : OptionalSerializer<GoalDocument>(GoalDocument.serializer())

internal object OptionalCategorySerializer : OptionalSerializer<CategoryName>(CategoryName.serializer())

internal object OptionalResultSerializer : OptionalSerializer<ResultName>(ResultName.serializer())

internal object OptionalTextSerializer : OptionalSerializer<String>(String.serializer())

// The library's own number and true/false readers also take them in quotes ("5", "true"). These do not.

private val jsonNumber = Regex("-?(0|[1-9][0-9]*)([.][0-9]+)?([eE][+-]?[0-9]+)?")
private val jsonWholeNumber = Regex("-?(0|[1-9][0-9]*)")

private fun Decoder.unquoted(pattern: Regex): String {
    val value = (this as JsonDecoder).decodeJsonElement() as? JsonPrimitive
    require(value != null && !value.isString && pattern.matches(value.content)) { "Wrong type" }
    return value.content
}

internal object WholeNumberSerializer : KSerializer<Long> {
    override val descriptor: SerialDescriptor = PrimitiveSerialDescriptor("WholeNumber", PrimitiveKind.LONG)

    override fun deserialize(decoder: Decoder): Long = decoder.unquoted(jsonWholeNumber).toLong()

    override fun serialize(
        encoder: Encoder,
        value: Long,
    ) = encoder.encodeLong(value)
}

internal object NumberSerializer : KSerializer<Double> {
    override val descriptor: SerialDescriptor = PrimitiveSerialDescriptor("Number", PrimitiveKind.DOUBLE)

    override fun deserialize(decoder: Decoder): Double = decoder.unquoted(jsonNumber).toDouble()

    override fun serialize(
        encoder: Encoder,
        value: Double,
    ) = encoder.encodeDouble(value)
}

internal object TrueOrFalseSerializer : KSerializer<Boolean> {
    private val trueOrFalse = Regex("true|false")

    override val descriptor: SerialDescriptor = PrimitiveSerialDescriptor("TrueOrFalse", PrimitiveKind.BOOLEAN)

    override fun deserialize(decoder: Decoder): Boolean = decoder.unquoted(trueOrFalse) == "true"

    override fun serialize(
        encoder: Encoder,
        value: Boolean,
    ) = encoder.encodeBoolean(value)
}
