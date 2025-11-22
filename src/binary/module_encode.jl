# Complete module encoding

export encode_module, write_module

"""
    encode_module(mod::WasmModule) -> Vector{UInt8}

Encode a complete WebAssembly module to binary format.
"""
function encode_module(mod::WasmModule)
    bytes = UInt8[]

    # Magic number and version
    append!(bytes, WASM_MAGIC)
    append!(bytes, WASM_VERSION)

    # Type section
    if !isempty(mod.types)
        append!(bytes, encode_type_section(mod.types))
    end

    # Import section
    if !isempty(mod.imports)
        append!(bytes, encode_import_section(mod.imports))
    end

    # Function section (just type indices)
    if !isempty(mod.functions)
        append!(bytes, encode_function_section(mod.functions))
    end

    # Table section
    if !isempty(mod.tables)
        append!(bytes, encode_table_section(mod.tables))
    end

    # Memory section
    if !isempty(mod.memories)
        append!(bytes, encode_memory_section(mod.memories))
    end

    # Global section
    if !isempty(mod.globals)
        append!(bytes, encode_global_section(mod.globals))
    end

    # Export section
    if !isempty(mod.exports)
        append!(bytes, encode_export_section(mod.exports))
    end

    # Start section
    if mod.start !== nothing
        append!(bytes, encode_start_section(mod.start))
    end

    # Element section
    if !isempty(mod.elements)
        append!(bytes, encode_element_section(mod.elements))
    end

    # Data count section (if needed for bulk memory)
    if mod.data_count !== nothing
        append!(bytes, encode_data_count_section(mod.data_count))
    end

    # Code section (function bodies)
    if !isempty(mod.functions)
        append!(bytes, encode_code_section(mod.functions))
    end

    # Data section
    if !isempty(mod.data)
        append!(bytes, encode_data_section(mod.data))
    end

    return bytes
end

"""
    encode_import_section(imports::Vector{ImportDesc}) -> Vector{UInt8}

Encode the import section.
"""
function encode_import_section(imports::Vector{ImportDesc})
    content = encode_u32(UInt32(length(imports)))
    for imp in imports
        append!(content, encode_name(imp.module_name))
        append!(content, encode_name(imp.name))

        if imp.desc isa Int32
            # Type index reference
            push!(content, 0x00)  # func
            append!(content, encode_u32(UInt32(imp.desc)))
        elseif imp.desc isa FuncType
            push!(content, 0x00)  # func
            # Should reference a type index, not inline
            error("Import with inline FuncType not supported, use type index")
        elseif imp.desc isa TableType
            push!(content, 0x01)  # table
            append!(content, encode_tabletype(imp.desc))
        elseif imp.desc isa MemType
            push!(content, 0x02)  # mem
            append!(content, encode_memtype(imp.desc))
        elseif imp.desc isa GlobalType
            push!(content, 0x03)  # global
            append!(content, encode_globaltype(imp.desc))
        end
    end
    return encode_section(ImportSection, content)
end

"""
    encode_function_section(functions::Vector{WasmFunction}) -> Vector{UInt8}

Encode the function section (type indices only).
"""
function encode_function_section(functions::Vector{WasmFunction})
    content = encode_u32(UInt32(length(functions)))
    for func in functions
        append!(content, encode_u32(func.type_idx))
    end
    return encode_section(FunctionSection, content)
end

"""
    encode_table_section(tables::Vector{WasmTable}) -> Vector{UInt8}

Encode the table section.
"""
function encode_table_section(tables::Vector{WasmTable})
    content = encode_u32(UInt32(length(tables)))
    for table in tables
        append!(content, encode_tabletype(table.type))
    end
    return encode_section(TableSection, content)
end

"""
    encode_memory_section(memories::Vector{WasmMemory}) -> Vector{UInt8}

Encode the memory section.
"""
function encode_memory_section(memories::Vector{WasmMemory})
    content = encode_u32(UInt32(length(memories)))
    for mem in memories
        append!(content, encode_memtype(mem.type))
    end
    return encode_section(MemorySection, content)
end

"""
    encode_global_section(globals::Vector{WasmGlobal}) -> Vector{UInt8}

Encode the global section.
"""
function encode_global_section(globals::Vector{WasmGlobal})
    content = encode_u32(UInt32(length(globals)))
    for glob in globals
        append!(content, encode_globaltype(glob.type))
        append!(content, encode_expression(glob.init))
    end
    return encode_section(GlobalSection, content)
end

"""
    encode_export_section(exports::Vector{ExportDesc}) -> Vector{UInt8}

Encode the export section.
"""
function encode_export_section(exports::Vector{ExportDesc})
    content = encode_u32(UInt32(length(exports)))
    for exp in exports
        append!(content, encode_name(exp.name))
        push!(content, UInt8(exp.kind))
        append!(content, encode_u32(exp.idx))
    end
    return encode_section(ExportSection, content)
end

"""
    encode_start_section(start_idx::UInt32) -> Vector{UInt8}

Encode the start section.
"""
function encode_start_section(start_idx::UInt32)
    content = encode_u32(start_idx)
    return encode_section(StartSection, content)
end

"""
    encode_element_section(elements::Vector{WasmElement}) -> Vector{UInt8}

Encode the element section.
"""
function encode_element_section(elements::Vector{WasmElement})
    content = encode_u32(UInt32(length(elements)))
    for elem in elements
        # Simplified encoding (mode 0)
        push!(content, 0x00)
        append!(content, encode_expression(elem.offset))
        append!(content, encode_u32(UInt32(length(elem.init))))
        for func_idx in elem.init
            append!(content, encode_u32(func_idx))
        end
    end
    return encode_section(ElementSection, content)
end

"""
    encode_data_count_section(count::UInt32) -> Vector{UInt8}

Encode the data count section.
"""
function encode_data_count_section(count::UInt32)
    content = encode_u32(count)
    return encode_section(DataCountSection, content)
end

"""
    encode_code_section(functions::Vector{WasmFunction}) -> Vector{UInt8}

Encode the code section (function bodies).
"""
function encode_code_section(functions::Vector{WasmFunction})
    content = encode_u32(UInt32(length(functions)))
    for func in functions
        # Encode function body
        body_bytes = UInt8[]

        # Encode locals
        append!(body_bytes, encode_u32(UInt32(length(func.locals))))
        for (count, type) in func.locals
            append!(body_bytes, encode_u32(count))
            append!(body_bytes, encode_valtype(type))
        end

        # Encode instructions
        append!(body_bytes, encode_expression(func.body))

        # Prepend size
        append!(content, encode_u32(UInt32(length(body_bytes))))
        append!(content, body_bytes)
    end
    return encode_section(CodeSection, content)
end

"""
    encode_data_section(data::Vector{WasmData}) -> Vector{UInt8}

Encode the data section.
"""
function encode_data_section(data::Vector{WasmData})
    content = encode_u32(UInt32(length(data)))
    for d in data
        # Simplified encoding (mode 0 - active)
        push!(content, 0x00)
        append!(content, encode_expression(d.offset))
        append!(content, encode_u32(UInt32(length(d.data))))
        append!(content, d.data)
    end
    return encode_section(DataSection, content)
end

"""
    write_module(filename::String, mod::WasmModule)

Write a WebAssembly module to a file.
"""
function write_module(filename::String, mod::WasmModule)
    bytes = encode_module(mod)
    write(filename, bytes)
end
