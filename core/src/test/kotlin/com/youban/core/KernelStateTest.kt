package com.youban.core

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.BeforeClass
import org.junit.Test
import java.io.File

/**
 * 设备调用的入口 `Kernel.state`：喂事件流与当日方案，看输出的 `CommitState`。
 *
 * 这是 `docs/CLEANUP.md` 第 2 步的第一批：纯逻辑测试跑在 JVM 上，不起 Android，也不需要第二份实现来对照。
 * 输入形状就是设备给的形状（事件流 + 方案 + 身份 + 强度档），不是夹具那套 DSL——把 341 个 case 的输入
 * 补齐是第 3 步要做的事。
 *
 * 期望值的出处：`spec/COMMIT.md`（段内 honored、到期 due、超出宽限 overdue）与 D90（设备没带题库时
 * 不把题摆成答得了的到期项）。开关只有一处：`contract/contract.json` 的
 * `contentPack.onDevice.carried`，契约现在写 false。
 */
class KernelStateTest {

    companion object {
        /** 契约路径：从测试的工作目录往上找，不写死绝对路径。 */
        lateinit var contractPath: String

        @JvmStatic
        @BeforeClass
        fun loadContract() {
            var dir = File(System.getProperty("user.dir")).absoluteFile
            while (!File(dir, "contract/contract.json").isFile) {
                dir = dir.parentFile ?: error("找不到 contract/contract.json（从 ${System.getProperty("user.dir")} 往上找）")
            }
            contractPath = File(dir, "contract/contract.json").absolutePath
            Commit.useContract(contractPath)
        }
    }

    /** 当日方案：一小时额度，半小时宽限。练习线没到点，所以到期项是题。 */
    private val plan = """{"allowanceMs":3600000,"graceMs":1800000}"""

    private fun state(watchedMs: Long, carried: Boolean? = null): Map<String, Any?> {
        val events = if (watchedMs == 0L) {
            ""
        } else {
            """{"kind":"WATCHED","profile":"member:kid","fields":{"ms":$watchedMs}}"""
        }
        // carried 省略 = 设备调用方式：内核读 contract/contract.json 的 contentPack.onDevice.carried。
        return Json.parse(Kernel.state(events, plan, "member:kid", "negotiated", null, null, carried))
            as Map<String, Any?>
    }

    private fun due(s: Map<String, Any?>) = s["due"] as Map<*, *>

    /** 界面照着这份 JSON 画，所以字段清单以契约为准，不多不少（契约改了这里就红）。 */
    @Test
    fun commitStateFieldsMatchContract() {
        val contract = Json.parse(File(contractPath).readText()) as Map<String, Any?>
        val fields = ((contract["commitState"] as Map<String, Any?>)["fields"] as List<*>).map { it.toString() }.sorted()
        assertEquals(fields, state(0L).keys.sorted())
    }

    /** 段内：只给状态，不给到期项（`spec/COMMIT.md#COMMIT-01`）。 */
    @Test
    fun withinAllowanceIsHonored() {
        val s = state(0L)
        assertEquals("honored", s["status"])
        assertEquals("L1", s["tier"])
        assertEquals(null, s["due"])
        assertTrue(s["panels"].toString(), (s["panels"] as List<*>).any { it.toString().contains("还剩") })
    }

    /**
     * 设备没带题库（契约 contentPack.onDevice.carried = false）：「还差 N 题」与角标上那个剩余题数都是
     * 兑现不了的承诺，不能出现（D90）。结果是 L1.5 的 ambient，只说当前模式与原因。
     */
    @Test
    fun quizNotAnswerableWhenPackNotCarried() {
        val s = state(2_400_000L)
        assertEquals("due", s["status"])
        assertEquals("L1.5", s["tier"])
        assertEquals("ambient", due(s)["mode"])
        assertEquals("none", (due(s)["deficit"] as Map<*, *>)["kind"])
        assertEquals(listOf("self"), s["surface"])
    }

    /** 同一份输入，只是设备带了题库：题摆得出来，focused 形态要先请求暂停，surface 多一层 overlay。 */
    @Test
    fun quizAnswerableWhenPackCarried() {
        val s = state(2_400_000L, carried = true)
        assertEquals("due", s["status"])
        assertEquals("L2", s["tier"])
        assertEquals("focused", due(s)["mode"])
        assertEquals("questions", (due(s)["deficit"] as Map<*, *>)["kind"])
        assertTrue((s["surface"] as List<*>).contains("overlay"))
    }

    /** 超出宽限：status 换成 overdue，panels 给出超出的分钟数（`spec/COMMIT.md` COMMIT-04）。 */
    @Test
    fun beyondGraceIsOverdue() {
        val s = state(6_000_000L)
        assertEquals("overdue", s["status"])
        assertEquals(null, s["due"])
        assertTrue(s["panels"].toString(), (s["panels"] as List<*>).any { it.toString().contains("超出 40 分钟") })
    }

    /** 一条事件也没有的新设备：按契约的默认表垫底，panels 不能念出「超出」（AGREE-13）。 */
    @Test
    fun emptyLedgerUsesContractDefaults() {
        val emptyPlan = "{}"
        val s = Json.parse(Kernel.state("", emptyPlan, "member:kid", "negotiated", null)) as Map<String, Any?>
        assertFalse(s["panels"].toString(), (s["panels"] as List<*>).any { it.toString().contains("超出") })
    }
}
