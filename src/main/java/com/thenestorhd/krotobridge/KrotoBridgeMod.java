package com.thenestorhd.krotobridge;

import com.mojang.logging.LogUtils;
import net.neoforged.bus.api.IEventBus;
import net.neoforged.fml.ModContainer;
import net.neoforged.fml.common.Mod;
import net.neoforged.neoforge.common.NeoForge;
import net.neoforged.neoforge.event.server.ServerStartedEvent;
import org.slf4j.Logger;

/** Server-side entry point. No client-only classes are registered here. */
@Mod(KrotoBridgeMod.MOD_ID)
public final class KrotoBridgeMod {
    public static final String MOD_ID = "krotobridge";
    public static final Logger LOGGER = LogUtils.getLogger();

    public KrotoBridgeMod(IEventBus modEventBus, ModContainer modContainer) {
        NeoForge.EVENT_BUS.addListener(this::onServerStarted);
        LOGGER.info("KrotoBridge {} initialized.", modContainer.getModInfo().getVersion());
    }

    private void onServerStarted(ServerStartedEvent event) {
        LOGGER.info("KrotoBridge server runtime started. Integrations are not enabled yet.");
    }
}
