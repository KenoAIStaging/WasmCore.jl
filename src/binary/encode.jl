# Binary encoding for WebAssembly modules

export encode_module, encode_section

# WebAssembly binary magic number and version
const WASM_MAGIC = UInt8[0x00, 0x61, 0x73, 0x6d]
const WASM_VERSION = UInt8[0x01, 0x00, 0x00, 0x00]

# Section IDs
@enum SectionID::UInt8 begin
    CustomSection = 0
    TypeSection = 1
    ImportSection = 2
    FunctionSection = 3
    TableSection = 4
    MemorySection = 5
    GlobalSection = 6
    ExportSection = 7
    StartSection = 8
    ElementSection = 9
    CodeSection = 10
    DataSection = 11
    DataCountSection = 12
end

"""
    encode_name(name::String) -> Vector{UInt8}

Encode a UTF-8 name with length prefix.
"""
function encode_name(name::String)
    bytes = Vector{UInt8}(name)
    return [encode_u32(UInt32(length(bytes)))..., bytes...]
end

"""
    encode_valtype(vt) -> Vector{UInt8}

Encode a value type to bytes.
"""
function encode_valtype(vt::ValType)
    if vt isa NumType
        return [UInt8(vt)]
    elseif vt isa VecType
        return [UInt8(vt)]
    elseif vt isa RefType
        # Encode reference type with nullability
        ht_bytes = encode_heaptype(vt.heap_type)
        if vt.nullable
            return [0x63, ht_bytes...]  # ref null ht
        else
            return [0x64, ht_bytes...]  # ref ht
        end
    else
        error("Unknown value type: $vt")
    end
end

"""
    encode_heaptype(ht::HeapType) -> Vector{UInt8}

Encode a heap type to bytes.
"""
function encode_heaptype(ht::HeapType)
    if ht isa FuncHeap
        return [0x70]
    elseif ht isa ExternHeap
        return [0x6F]
    elseif ht isa AnyHeap
        return [0x6E]
    elseif ht isa EqHeap
        return [0x6D]
    elseif ht isa I31Heap
        return [0x6C]
    elseif ht isa StructHeap
        return [0x6B]
    elseif ht isa ArrayHeap
        return [0x6A]
    elseif ht isa NoneHeap
        return [0x71]
    elseif ht isa NoExternHeap
        return [0x72]
    elseif ht isa NoFuncHeap
        return [0x73]
    elseif ht isa ConcreteHeap
        return encode_s32(ht.idx)
    else
        error("Unknown heap type: $ht")
    end
end

"""
    encode_resulttype(rt::ResultType) -> Vector{UInt8}

Encode a result type (vector of value types).
"""
function encode_resulttype(rt::ResultType)
    bytes = encode_u32(UInt32(length(rt)))
    for vt in rt
        append!(bytes, encode_valtype(vt))
    end
    return bytes
end

"""
    encode_functype(ft::FuncType) -> Vector{UInt8}

Encode a function type.
"""
function encode_functype(ft::FuncType)
    bytes = [0x60]  # functype tag
    append!(bytes, encode_resulttype(ft.params))
    append!(bytes, encode_resulttype(ft.results))
    return bytes
end

"""
    encode_structtype(st::StructType) -> Vector{UInt8}

Encode a struct type (GC).
"""
function encode_structtype(st::StructType)
    bytes = [0x5F]  # structtype tag
    append!(bytes, encode_u32(UInt32(length(st.fields))))
    for field in st.fields
        append!(bytes, encode_fieldtype(field))
    end
    return bytes
end

"""
    encode_arraytype(at::ArrayType) -> Vector{UInt8}

Encode an array type (GC).
"""
function encode_arraytype(at::ArrayType)
    bytes = [0x5E]  # arraytype tag
    append!(bytes, encode_fieldtype(at.elem_type))
    return bytes
end

"""
    encode_fieldtype(ft::FieldType) -> Vector{UInt8}

Encode a field type (GC).
"""
function encode_fieldtype(ft::FieldType)
    bytes = encode_valtype(ft.val_type)
    push!(bytes, UInt8(ft.mut))
    return bytes
end

"""
    encode_limits(limits::Limits) -> Vector{UInt8}

Encode memory/table limits.
"""
function encode_limits(limits::Limits)
    if limits.max === nothing
        return [0x00, encode_u32(limits.min)...]
    else
        return [0x01, encode_u32(limits.min)..., encode_u32(limits.max)...]
    end
end

"""
    encode_memtype(mt::MemType) -> Vector{UInt8}

Encode a memory type.
"""
function encode_memtype(mt::MemType)
    return encode_limits(mt.limits)
end

"""
    encode_tabletype(tt::TableType) -> Vector{UInt8}

Encode a table type.
"""
function encode_tabletype(tt::TableType)
    bytes = encode_valtype(tt.elem_type)
    append!(bytes, encode_limits(tt.limits))
    return bytes
end

"""
    encode_globaltype(gt::GlobalType) -> Vector{UInt8}

Encode a global type.
"""
function encode_globaltype(gt::GlobalType)
    bytes = encode_valtype(gt.val_type)
    push!(bytes, UInt8(gt.mut))
    return bytes
end

"""
    encode_instruction(instr::Instruction) -> Vector{UInt8}

Encode a single instruction.
"""
function encode_instruction(instr::Instruction)
    bytes = UInt8[]

    if instr isa SimpleInstr
        push!(bytes, instr.opcode)
    elseif instr isa BlockInstr
        push!(bytes, instr.opcode)
        # Encode blocktype (simplified - can be expanded)
        if instr.blocktype isa Int64
            append!(bytes, encode_s64(instr.blocktype))
        elseif instr.blocktype isa ValType
            append!(bytes, encode_valtype(instr.blocktype))
        end
        # Encode instructions
        for sub_instr in instr.instructions
            append!(bytes, encode_instruction(sub_instr))
        end
        push!(bytes, OP_END)
    elseif instr isa IfInstr
        push!(bytes, OP_IF)
        # Encode blocktype
        if instr.blocktype isa Int64
            append!(bytes, encode_s64(instr.blocktype))
        elseif instr.blocktype isa ValType
            append!(bytes, encode_valtype(instr.blocktype))
        end
        # Encode then branch
        for sub_instr in instr.then_instrs
            append!(bytes, encode_instruction(sub_instr))
        end
        # Encode else branch if present
        if !isempty(instr.else_instrs)
            push!(bytes, OP_ELSE)
            for sub_instr in instr.else_instrs
                append!(bytes, encode_instruction(sub_instr))
            end
        end
        push!(bytes, OP_END)
    elseif instr isa BrInstr
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.label_idx))
    elseif instr isa CallInstr
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.func_idx))
    elseif instr isa LocalInstr
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.local_idx))
    elseif instr isa GlobalInstr
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.global_idx))
    elseif instr isa ConstInstr
        if instr.type == I32
            push!(bytes, OP_I32_CONST)
            append!(bytes, encode_s32(Int32(instr.value)))
        elseif instr.type == I64
            push!(bytes, OP_I64_CONST)
            append!(bytes, encode_s64(Int64(instr.value)))
        elseif instr.type == F32
            push!(bytes, OP_F32_CONST)
            append!(bytes, reinterpret(UInt8, [Float32(instr.value)]))
        elseif instr.type == F64
            push!(bytes, OP_F64_CONST)
            append!(bytes, reinterpret(UInt8, [Float64(instr.value)]))
        end
    elseif instr isa RefNullInstr
        push!(bytes, OP_REF_NULL)
        append!(bytes, encode_heaptype(instr.heap_type))
    elseif instr isa RefFuncInstr
        push!(bytes, OP_REF_FUNC)
        append!(bytes, encode_u32(instr.func_idx))
    elseif instr isa StructNewInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.type_idx))
    elseif instr isa StructGetInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.type_idx))
        append!(bytes, encode_u32(instr.field_idx))
    elseif instr isa StructSetInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, GC_STRUCT_SET)
        append!(bytes, encode_u32(instr.type_idx))
        append!(bytes, encode_u32(instr.field_idx))
    elseif instr isa ArrayNewInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.type_idx))
    elseif instr isa ArrayGetInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_u32(instr.type_idx))
    elseif instr isa ArraySetInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, GC_ARRAY_SET)
        append!(bytes, encode_u32(instr.type_idx))
    elseif instr isa ArrayLenInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, GC_ARRAY_LEN)
    elseif instr isa RefTestInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_heaptype(instr.heap_type))
    elseif instr isa RefCastInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
        append!(bytes, encode_heaptype(instr.heap_type))
    elseif instr isa RefI31Instr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, GC_REF_I31)
    elseif instr isa I31GetInstr
        push!(bytes, OP_GC_PREFIX)
        push!(bytes, instr.opcode)
    else
        error("Unknown instruction type: $(typeof(instr))")
    end

    return bytes
end

"""
    encode_expression(instrs::Vector{Instruction}) -> Vector{UInt8}

Encode an expression (instruction sequence with implicit end).
"""
function encode_expression(instrs::Vector{Instruction})
    bytes = UInt8[]
    for instr in instrs
        append!(bytes, encode_instruction(instr))
    end
    push!(bytes, OP_END)  # Expressions end with 0x0B
    return bytes
end

"""
    encode_section(id::SectionID, content::Vector{UInt8}) -> Vector{UInt8}

Encode a section with its ID and size.
"""
function encode_section(id::SectionID, content::Vector{UInt8})
    bytes = [UInt8(id)]
    append!(bytes, encode_u32(UInt32(length(content))))
    append!(bytes, content)
    return bytes
end

"""
    encode_type_section(types::Vector{FuncType}) -> Vector{UInt8}

Encode the type section.
"""
function encode_type_section(types::Vector)
    content = encode_u32(UInt32(length(types)))
    for t in types
        if t isa FuncType
            append!(content, encode_functype(t))
        elseif t isa StructType
            append!(content, encode_structtype(t))
        elseif t isa ArrayType
            append!(content, encode_arraytype(t))
        elseif t isa RecType
            # Recursive types (GC extension)
            push!(content, 0x4E)  # rec
            append!(content, encode_u32(UInt32(length(t.types))))
            for subtype in t.types
                append!(content, encode_subtype(subtype))
            end
        else
            error("Unknown type: $(typeof(t))")
        end
    end
    return encode_section(TypeSection, content)
end

"""
    encode_subtype(st::SubType) -> Vector{UInt8}

Encode a subtype (GC).
"""
function encode_subtype(st::SubType)
    bytes = UInt8[]

    if !isempty(st.super_types)
        if st.final
            push!(bytes, 0x4F)  # sub final
        else
            push!(bytes, 0x50)  # sub
        end
        append!(bytes, encode_u32(UInt32(length(st.super_types))))
        for super_idx in st.super_types
            append!(bytes, encode_s32(super_idx))
        end
    end

    # Encode the composite type
    if st.composite.type_def isa FuncType
        append!(bytes, encode_functype(st.composite.type_def))
    elseif st.composite.type_def isa StructType
        append!(bytes, encode_structtype(st.composite.type_def))
    elseif st.composite.type_def isa ArrayType
        append!(bytes, encode_arraytype(st.composite.type_def))
    end

    return bytes
end
