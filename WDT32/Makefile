# =========================================================
# Auto Generate RTL Regblock + UVM RAL from ALL IP-XACT XML
# =========================================================

# Root folders
IP_ROOT  := THS/ip
RDL_DIR  := rdl
SCRIPT_DIR := scripts
FIX_SCRIPT := $(SCRIPT_DIR)/replace_addrmap_into_regfile.py

# Find all XML files inside THS/ip
XML_FILES := $(shell find $(IP_ROOT) -name "*.xml")

# Extract IP names
IP_NAMES := $(foreach f,$(XML_FILES),$(word 3,$(subst /, ,$(f))))

.PHONY: all clean help

# =========================================================
# Default target
# =========================================================
all: $(foreach ip,$(IP_NAMES),uvm_$(ip)/$(ip)_ral_pkg.sv)
	@echo ""
	@echo "========================================="
	@echo " ALL IPs GENERATED SUCCESSFULLY"
	@echo "========================================="

# =========================================================
# Template flow for each IP
# =========================================================
define GEN_FLOW

# XML source
$(1)_XML := $(shell find $(IP_ROOT)/$(1) -name "*.xml")

# RDL file
$(1)_RDL := $(RDL_DIR)/$(1).rdl

# Output folders
$(1)_RB_DIR  := rb_$(1)
$(1)_UVM_DIR := uvm_$(1)

# -----------------------------------------
# Step 1: Convert XML -> SystemRDL
# -----------------------------------------
$$($(1)_RDL): $$($(1)_XML)
	@echo ""
	@echo "[1/3] Converting $(1) XML -> SystemRDL..."
	@mkdir -p $(RDL_DIR)
	peakrdl systemrdl $$< -o $$@
	@echo "[1.5/3] Fixing hierarchy: addrmap -> regfile for $(1)..."
	python3 $(FIX_SCRIPT) $$@

# -----------------------------------------
# Step 2: Generate RTL Regblock
# -----------------------------------------
# Step 2 phu thuoc vao file RDL da duoc Step 1 convert va fix
$$($(1)_RB_DIR): $$($(1)_RDL)
	@echo "[2/3] Generating RTL Regblock for $(1)..."
	@mkdir -p $$@
	peakrdl regblock $$< -o $$@/ --cpuif apb4

# -----------------------------------------
# Step 3: Generate UVM RAL
# -----------------------------------------
$$($(1)_UVM_DIR)/$(1)_ral_pkg.sv: $$($(1)_RDL) $$($(1)_RB_DIR)
	@echo "[3/3] Generating UVM RAL for $(1)..."
	@mkdir -p $$($(1)_UVM_DIR)
	peakrdl uvm $$< -o $$@
	@echo "-----------------------------------------"
	@echo " Build $(1) DONE"
	@echo "-----------------------------------------"

endef

# Generate rules for all IPs
$(foreach ip,$(IP_NAMES),$(eval $(call GEN_FLOW,$(ip))))

# =========================================================
# Clean
# =========================================================
clean:
	@echo "Cleaning generated files..."
	@rm -rf $(RDL_DIR)
	@for ip in $(IP_NAMES); do \
		rm -rf rb_$$ip; \
		rm -rf uvm_$$ip; \
	done
	@echo "Clean complete."

# =========================================================
# Help
# =========================================================
help:
	@echo "Usage:"
	@echo "  make        : Generate RTL + UVM for all IPs"
	@echo "  make clean  : Remove generated files"
