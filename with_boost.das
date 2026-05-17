options gen2
options indenting = 4
options no_unused_block_arguments = false
options no_unused_function_arguments = false
options strict_smart_pointers = true

module with_boost shared private

require ast
require rtti
require daslib/ast_boost
require daslib/templates_boost

def public do_with(var self : auto(TT)&; b : block<(var a : TT) : void>) {
    invoke(b, self)
}

def public do_with(var self : auto(TT)&; b : block<(var a : TT)>) {
    return invoke(b, self)
}

[call_macro(name="with_")]
class WithMacro : AstCallMacro {
    //! with_(expr) $() { ... }  =>  with_boost::do_with(expr) $(var _ : T) { ... }
    //! blocks with return use the generic do_with overload that returns invoke result
    def override canVisitArgument(call : smart_ptr<ExprCallMacro>; argIndex : int) : bool {
        return argIndex == 0
    }
    def override visit(prog : ProgramPtr; mod : Module?; var call : smart_ptr<ExprCallMacro>) : ExpressionPtr {
        if (call.arguments |> length != 2) {
            macro_error(prog, call.at, "expecting with_(expr) block")
            return <- default<ExpressionPtr>
        }
        if (call.arguments[0]._type == null || call.arguments[0]._type.isAutoOrAlias) {
            macro_error(prog, call.at, "expression type is not inferred")
            return <- default<ExpressionPtr>
        }
        if (!(call.arguments[1] is ExprMakeBlock)) {
            macro_error(prog, call.at, "expecting with_(expr) block")
            return <- default<ExpressionPtr>
        }
        let mblk = call.arguments[1] as ExprMakeBlock
        let qblk = mblk._block as ExprBlock
        if (qblk.arguments |> length != 0) {
            macro_error(prog, call.at, "expecting block without arguments")
            return <- default<ExpressionPtr>
        }
        if (qblk.finalList |> length != 0) {
            macro_error(prog, call.at, "with_ does not support finally section")
            return <- default<ExpressionPtr>
        }
        var hasReturn = false
        for (e in qblk.list) {
            if (e is ExprReturn) {
                hasReturn = true
                break
            }
        }
        var inscope blkArgType <- clone_type(call.arguments[0]._type)
        blkArgType.flags &= ~TypeDeclFlags.ref
        blkArgType.flags &= ~TypeDeclFlags.constant
        blkArgType.flags |= TypeDeclFlags.removeConstant
        var inscope blkArg <- new Variable(at = call.at,
            name := "_",
            _type <- clone_type(blkArgType)
        )
        var inscope newQblk <- new ExprBlock(at = qblk.at,
            returnType <- (qblk.returnType != null && !qblk.returnType.isVoid) ? clone_type(qblk.returnType)
                : (hasReturn ? new TypeDecl(at = qblk.at, baseType = Type.autoinfer) : new TypeDecl(at = qblk.at, baseType = Type.tVoid)),
            arguments := array<VariablePtr>(blkArg),
            blockFlags = qblk.blockFlags | ExprBlockFlags.isClosure
        )
        for (e in qblk.list) {
            newQblk.list |> emplace_new <| clone_expression(e)
        }
        var inscope newMblk <- new ExprMakeBlock(at = call.at, _block <- newQblk)
        return <- qmacro(with_boost::do_with($e(call.arguments[0]), $e(newMblk)))
    }
}
