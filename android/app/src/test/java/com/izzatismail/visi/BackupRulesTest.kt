package com.izzatismail.visi

import org.junit.Assert.assertEquals
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

/** ADR-006 section 1 (BAK-3): nothing reaches cloud backup; phone transfer carries the library and state. */
class BackupRulesTest {
    private data class Rule(
        val kind: String,
        val domain: String,
        val path: String,
        val requireFlags: String,
    )

    private val transferred = setOf("library/", "state/")

    // Unit tests run with the module folder as the working directory.
    private fun root(name: String): Element =
        DocumentBuilderFactory
            .newInstance()
            .newDocumentBuilder()
            .parse(File("src/main/res/xml/$name"))
            .documentElement

    private fun Element.children(): List<Element> =
        (0 until childNodes.length).mapNotNull { childNodes.item(it) as? Element }

    private fun Element.rules(): List<Rule> =
        children().map {
            Rule(it.tagName, it.getAttribute("domain"), it.getAttribute("path"), it.getAttribute("requireFlags"))
        }

    @Test
    fun android10And11IncludeOnlyForPhoneTransfer() {
        val expected = transferred.map { Rule("include", "file", it, "deviceToDeviceTransfer") }.toSet()
        val rules = root("backup_rules.xml").rules()
        assertEquals(expected, rules.toSet())
        assertEquals(expected.size, rules.size)
    }

    @Test
    fun android12CloudBackupExcludesEveryDomain() {
        val domains =
            listOf(
                "root",
                "file",
                "database",
                "sharedpref",
                "external",
                "device_root",
                "device_file",
                "device_database",
                "device_sharedpref",
            )
        val expected = domains.map { Rule("exclude", it, ".", "") }.toSet()
        assertEquals(expected, section("cloud-backup").rules().toSet())
    }

    @Test
    fun android12TransferIncludesOnlyLibraryAndState() {
        val expected = transferred.map { Rule("include", "file", it, "") }.toSet()
        assertEquals(expected, section("device-transfer").rules().toSet())
    }

    @Test
    fun android12RulesHaveNoOtherSection() {
        val sections = root("data_extraction_rules.xml").children().map { it.tagName }
        assertEquals(listOf("cloud-backup", "device-transfer"), sections)
    }

    private fun section(name: String): Element =
        root("data_extraction_rules.xml").children().single { it.tagName == name }
}
