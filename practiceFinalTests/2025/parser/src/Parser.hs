module Parser where

import Types
import Lexer
import Examples

import Data.Maybe
import GHC.Conc (par)

------------------------------------------------------------------------------
-- Given...

showToken :: Token -> String
showToken (Ident v) = v
showToken (Nat v) = show v
showToken WhileTok = "while"
showToken t = [head [c | (c, t') <- tokenTable, t == t']]

printParse :: String -> IO ()
printParse input = either printError printOK (parse input)
  where
    printOK prog = putStrLn "Parse successful..." >> print prog
    printError err = putStr "Parse error: " >> printError' err
    printError'' t s = putStrLn (s ++ " expected, but " ++
                                 maybe "nothing" showToken t ++ " found")
    printError' (BadChar c) = do putStr "Unrecognised character: "
                                 putStrLn [c]
    printError' (Unexpected t t') = printError'' t (showToken t')
    printError' (StmtNotFound t) = printError'' t "Statement"
    printError' (ExprNotFound t) = printError'' t "Expression"
    printError' (IntNotFound t) = printError'' t "Integer literal"
    printError' (UnparsedInput toks) = putStrLn ("Unparsed input: " ++
                                                 unwords (map showToken toks))

------------------------------------------------------------------------------

-- Given...
mHead :: [a] -> Maybe a
mHead (x : _) = Just x
mHead _ = Nothing

checkTok :: Token -> [Token] -> Either Error [Token]
checkTok expected tokenList = 
  case mHead tokenList of
    Nothing -> Left $ Unexpected Nothing expected
    Just x -> case x == expected of
      False -> Left $ Unexpected (Just x) expected
      True -> Right $ drop 1 tokenList

parseAtom :: Parser Expr
parseAtom (Minus : Nat x : rest) = Right (rest, Val $ negate x)
parseAtom (Minus : rest) = Left $ IntNotFound (mHead rest)
parseAtom (Nat x : rest) = Right (rest, Val x)
parseAtom (Ident x : rest ) = Right (rest, Var x)
parseAtom (LParen:rest) = do
  (rest', atom) <- parseExpr rest
  rest'' <- checkTok RParen rest'
  Right (rest'', atom)
parseAtom rs = Left $ ExprNotFound $ mHead rs


parseGeneral subParser constructor tokenSeperator toks = do
  (toks', left) <- subParser toks
  helper toks' left
  where
    helper (t:tokens) curExpr
      | t == tokenSeperator =
          subParser tokens >>=
          \(tokens', newExpr) -> helper tokens' (constructor curExpr newExpr)
    helper tokens curExpr = Right (tokens, curExpr)


parseTerm :: Parser Expr
parseTerm = parseGeneral parseAtom Mul Times

parseExpr :: Parser Expr
parseExpr = parseGeneral parseTerm Add Plus

parseStmt :: Parser Stmt
parseStmt (Ident x: Eq: rest) = parseExpr rest >>= 
  (\(rest',expr) -> Right (rest', Asgn x expr))
parseStmt tokens = Left $ StmtNotFound $ mHead tokens

parseBlock :: Parser Block
parseBlock toks = do
  (toks',stmt) <- parseStmt toks
  helper toks' [stmt]
  where
    helper [] acc = Right $ ([],reverse $ acc)
    helper (Semi:toks) acc = 
      parseStmt toks >>=
        \(toks',newStmt) -> helper toks' (newStmt:acc)
    helper toks _ = Left $ Unexpected (mHead toks) Semi


parse :: String -> Either Error Program
parse input = do
  tokens <- tokenise input
  (rest,program) <- parseBlock tokens
  case rest of
    [] -> Right program
    _ -> Left $ UnparsedInput rest
