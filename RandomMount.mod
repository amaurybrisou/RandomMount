<?xml version="1.0" encoding="UTF-8"?>
<ModuleFile xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" >

	<UiMod name="RandomMount" version="0.2.0" date="21/02/2026" autoenabled="true">
		<Author name="Braguette | Sorceress" email="erolgamer@hotmail.fr" />
    	<Description text="Randomly choose the best mount. /rm show to open settings UI."/>
		<VersionSettings gameVersion="1.4.5" windowsVersion="1.0" savedVariablesVersion="1.0" />
		<WARInfo>
			<Categories>
				<Category name="ITEMS_INVENTORY" />
				<Category name="BUFFS_DEBUFFS" />
				<Category name="OTHER" />
			</Categories>
			<Careers>
				<Career name="BLACKGUARD" />
				<Career name="WITCH_ELF" />
				<Career name="DISCIPLE" />
				<Career name="SORCERER" />
				<Career name="IRON_BREAKER" />
				<Career name="SLAYER" />
				<Career name="RUNE_PRIEST" />
				<Career name="ENGINEER" />
				<Career name="BLACK_ORC" />
				<Career name="CHOPPA" />
				<Career name="SHAMAN" />
				<Career name="SQUIG_HERDER" />
				<Career name="WITCH_HUNTER" />
				<Career name="KNIGHT" />
				<Career name="BRIGHT_WIZARD" />
				<Career name="WARRIOR_PRIEST" />
				<Career name="CHOSEN" />
				<Career name="MARAUDER" />
				<Career name="ZEALOT" />
				<Career name="MAGUS" />
				<Career name="SWORDMASTER" />
				<Career name="SHADOW_WARRIOR" />
				<Career name="WHITE_LION" />
				<Career name="ARCHMAGE" />
			</Careers>
		</WARInfo>

		<Dependencies>
			<Dependency name="EASystem_Utils"/>
			<Dependency name="EA_MacroWindow" />
			<Dependency name="LibSlash" forceEnable="true" />
		</Dependencies>

		<Files>
			<File name="RandomMountConstants.lua"/>
			<File name="RandomMountCore.lua"/>
			<File name="RandomMountUI.xml"/>
			<File name="RandomMountUI.lua"/>
			<File name="RandomMount.lua"/>
		</Files>

		<OnInitialize>
			<CallFunction name="RandomMount.Initialize"/>
		</OnInitialize>

		<OnShutdown>
				<CallFunction name="RandomMount.Shutdown"/>
      	</OnShutdown>

		<SavedVariables>
			<SavedVariable name="RandomMount.Settings"/>
		</SavedVariables>

	</UiMod>

</ModuleFile>