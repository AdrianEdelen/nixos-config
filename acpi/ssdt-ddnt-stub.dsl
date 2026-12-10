/*
 * Stub for \_SB.PC00.RP09.PEGP.DDNT on ThinkPad T14 Gen 2i (20W1) without a dGPU.
 *
 * Lenovo's DPTF table (SSDT "DptfTabl", sensor SEN4 "Sensor 4 GPU S3") calls
 * PEGP.DDNT from its _TMP method to pass the temperature to the NVIDIA dGPU.
 * DDNT is defined only by the dGPU's own SSDT, which this model does not have,
 * so every temperature read fails with AE_NOT_FOUND. The return value is unused,
 * so a no-op method is enough to let _TMP complete.
 *
 * Loaded as an additional table via the initrd (see acpi-override.nix).
 */
DefinitionBlock ("", "SSDT", 2, "NIXOS", "DDNTSTUB", 0x00000001)
{
    External (\_SB.PC00.RP09.PEGP, DeviceObj)

    Scope (\_SB.PC00.RP09.PEGP)
    {
        Method (DDNT, 1, NotSerialized)
        {
        }
    }
}
