/*
 * ThinkPad P14s Gen 5 AMD (21MEA002CD, BIOS R2LET41W / EC R2LHT30W)
 *
 * Additive SSDT loaded via initrd ACPI table upgrade (CONFIG_ACPI_TABLE_UPGRADE).
 * Mutates \_SB.PCI0.LPC0.EC0.HKEY.STTS performance entry (MBID=1, TICF=0x0D,
 * TICC=0x00110000, FLPF=0x36) in-place at table-load time via module-level AML,
 * leaving the firmware DSDT untouched.
 *
 * Strictly validates the table layout, unique row match, and stock factory
 * values before writing; if a future BIOS changes any of them, this becomes
 * a harmless no-op.
 *
 * Target changes on STTS[16] (performance, FLPF=0x36 dual-fan curve kept):
 *   0x22 (STT_APU): 0x2E00 (46.0 C)   -> 0x3700 (55.0 C)
 *   0x2E (STT_MIN): 0x7148 (29000 mW) -> 0xA410 (42000 mW)
 *   0x07 (SPPT):    0x8CA0 (36000 mW) -> 0xA410 (42000 mW)
 *   0x06 (FPPT):    0xC738 (51000 mW) -> kept at 51000 mW (verified only)
 *   0x03 (Tctl):    0x0060 (96 C)     -> 0x0055 (85 C)
 */
DefinitionBlock ("", "SSDT", 2, "CUSTOM", "RYZNBST", 0x00000001)
{
    External (\_SB.PCI0.LPC0.EC0.HKEY.STTI, PkgObj)
    External (\_SB.PCI0.LPC0.EC0.HKEY.STTS, PkgObj)

    Scope (\_SB)
    {
        Method (RBST, 0, Serialized)
        {
            If ((!CondRefOf (\_SB.PCI0.LPC0.EC0.HKEY.STTI) || !CondRefOf (\_SB.PCI0.LPC0.EC0.HKEY.STTS)))
            {
                Return (Zero)
            }

            If (((ObjectType (\_SB.PCI0.LPC0.EC0.HKEY.STTI) != 0x04) || (ObjectType (\_SB.PCI0.LPC0.EC0.HKEY.STTS) != 0x04)))
            {
                Return (Zero)
            }

            If ((SizeOf (\_SB.PCI0.LPC0.EC0.HKEY.STTI) != 0x15))
            {
                Return (Zero)
            }

            /* Find unique matching row: MBID=1, TICF=0x0D, TICC=0x00110000 */
            Local0 = Zero
            Local1 = SizeOf (\_SB.PCI0.LPC0.EC0.HKEY.STTS)
            Local3 = 0xFFFFFFFF
            Local4 = Zero
            While ((Local0 < Local1))
            {
                Local2 = DerefOf (\_SB.PCI0.LPC0.EC0.HKEY.STTS [Local0])
                If ((ObjectType (Local2) == 0x04))
                {
                    If (((DerefOf (Local2 [0x00]) == 0x01) && ((DerefOf (Local2 [0x01]) == 0x0D) && (DerefOf (Local2 [0x02]) == 0x00110000))))
                    {
                        Local3 = Local0
                        Local4++
                    }
                }

                Local0++
            }

            If ((Local4 != One))
            {
                Return (Zero)
            }

            /* Verify fan profile and all five stock columns before committing */
            Local2 = DerefOf (\_SB.PCI0.LPC0.EC0.HKEY.STTS [Local3])
            If ((DerefOf (Local2 [0x07]) != 0x36))
            {
                Return (Zero)
            }

            Local0 = Zero
            Local4 = Zero
            While ((Local0 < 0x15))
            {
                Local1 = DerefOf (\_SB.PCI0.LPC0.EC0.HKEY.STTI [Local0])
                Local5 = (Local0 + 0x08)
                If ((Local1 == 0x22))
                {
                    If ((((Local4 & 0x01) != Zero) || (DerefOf (Local2 [Local5]) != 0x2E00)))
                    {
                        Return (Zero)
                    }

                    Local2 [Local5] = 0x3700
                    Local4 |= 0x01
                }
                ElseIf ((Local1 == 0x2E))
                {
                    If ((((Local4 & 0x02) != Zero) || (DerefOf (Local2 [Local5]) != 0x7148)))
                    {
                        Return (Zero)
                    }

                    Local2 [Local5] = 0xA410
                    Local4 |= 0x02
                }
                ElseIf ((Local1 == 0x07))
                {
                    If ((((Local4 & 0x04) != Zero) || (DerefOf (Local2 [Local5]) != 0x8CA0)))
                    {
                        Return (Zero)
                    }

                    Local2 [Local5] = 0xA410
                    Local4 |= 0x04
                }
                ElseIf ((Local1 == 0x06))
                {
                    If ((((Local4 & 0x08) != Zero) || (DerefOf (Local2 [Local5]) != 0xC738)))
                    {
                        Return (Zero)
                    }

                    Local4 |= 0x08
                }
                ElseIf ((Local1 == 0x03))
                {
                    If ((((Local4 & 0x10) != Zero) || (DerefOf (Local2 [Local5]) != 0x60)))
                    {
                        Return (Zero)
                    }

                    Local2 [Local5] = 0x55
                    Local4 |= 0x10
                }

                Local0++
            }

            If ((Local4 != 0x1F))
            {
                Return (Zero)
            }

            \_SB.PCI0.LPC0.EC0.HKEY.STTS [Local3] = Local2
            Return (One)
        }

        RBST ()
    }
}
