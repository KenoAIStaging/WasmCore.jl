# WebAssembly Module Definition

export WasmModule, WasmFunction, WasmGlobal, WasmMemory, WasmTable
export WasmImport, WasmExport, WasmElement, WasmData
export ImportDesc, ExportDesc

# Import descriptor
struct ImportDesc
    module_name::String
    name::String
    desc::Union{FuncType, TableType, MemType, GlobalType, Int32}  # Int32 for type index
end

# Export kind
@enum ExportKind::UInt8 begin
    FuncExport = 0x00
    TableExport = 0x01
    MemExport = 0x02
    GlobalExport = 0x03
end

# Export descriptor
struct ExportDesc
    name::String
    kind::ExportKind
    idx::UInt32
end

# Function definition
struct WasmFunction
    type_idx::UInt32
    locals::Vector{Tuple{UInt32, ValType}}  # (count, type) pairs
    body::Vector{Instruction}
end

# Global definition
struct WasmGlobal
    type::GlobalType
    init::Vector{Instruction}
end

# Memory definition
struct WasmMemory
    type::MemType
end

# Table definition
struct WasmTable
    type::TableType
end

# Element segment
struct WasmElement
    table_idx::UInt32
    offset::Vector{Instruction}
    init::Vector{UInt32}  # Function indices
end

# Data segment
struct WasmData
    mem_idx::UInt32
    offset::Vector{Instruction}
    data::Vector{UInt8}
end

# Complete WebAssembly Module
mutable struct WasmModule
    types::Vector{Union{FuncType, StructType, ArrayType, RecType}}
    imports::Vector{ImportDesc}
    functions::Vector{WasmFunction}
    tables::Vector{WasmTable}
    memories::Vector{WasmMemory}
    globals::Vector{WasmGlobal}
    exports::Vector{ExportDesc}
    start::Union{Nothing, UInt32}
    elements::Vector{WasmElement}
    data::Vector{WasmData}
    data_count::Union{Nothing, UInt32}

    function WasmModule()
        new([], [], [], [], [], [], [], nothing, [], [], nothing)
    end
end

# Helper functions for module construction
function add_type!(mod::WasmModule, t::Union{FuncType, StructType, ArrayType, RecType})
    push!(mod.types, t)
    return length(mod.types) - 1  # Return index
end

function add_import!(mod::WasmModule, imp::ImportDesc)
    push!(mod.imports, imp)
    return length(mod.imports) - 1
end

function add_function!(mod::WasmModule, func::WasmFunction)
    push!(mod.functions, func)
    return length(mod.functions) - 1
end

function add_table!(mod::WasmModule, table::WasmTable)
    push!(mod.tables, table)
    return length(mod.tables) - 1
end

function add_memory!(mod::WasmModule, mem::WasmMemory)
    push!(mod.memories, mem)
    return length(mod.memories) - 1
end

function add_global!(mod::WasmModule, glob::WasmGlobal)
    push!(mod.globals, glob)
    return length(mod.globals) - 1
end

function add_export!(mod::WasmModule, exp::ExportDesc)
    push!(mod.exports, exp)
    return length(mod.exports) - 1
end

function add_element!(mod::WasmModule, elem::WasmElement)
    push!(mod.elements, elem)
    return length(mod.elements) - 1
end

function add_data!(mod::WasmModule, data::WasmData)
    push!(mod.data, data)
    return length(mod.data) - 1
end
