module Main where

import Control.Exception (SomeException, evaluate, try)
import Control.Monad (forM)
import System.Exit (exitFailure, exitSuccess)

import Types
import Examples
import Parser

--------------------------------------------------------------------------
-- Tiny test harness

data Test = Test String (IO (Either String ()))

(==>) :: (Show a, Eq a) => (String, a) -> a -> Test
(name, actual) ==> expected = (name, actual) `oneOf` [expected]
infix 1 ==>

-- For the cases where the specification allows more than one answer
oneOf :: (Show a, Eq a) => (String, a) -> [a] -> Test
oneOf (name, actual) allowed = Test name $ do
  r <- try (evaluate (actual `elem` allowed))
  return $ case r of
    Left ex     -> Left ("exception: " ++ takeWhile (/= '\n') (show (ex :: SomeException)))
    Right True  -> Right ()
    Right False -> Left ("expected: " ++ foldr1 (\a b -> a ++ "\n             or: " ++ b) (map show allowed)
                         ++ "\n      got:      " ++ show actual)
infix 1 `oneOf`

section :: String -> [Test] -> IO (Int, Int)
section title ts = do
  putStrLn ("\n== " ++ title ++ " ==")
  rs <- forM ts $ \(Test n act) -> do
    r <- act
    case r of
      Right () -> putStrLn ("  PASS  " ++ n) >> return True
      Left msg -> putStrLn ("  FAIL  " ++ n ++ "\n      " ++ msg) >> return False
  let p = length (filter id rs)
  putStrLn ("  " ++ show p ++ "/" ++ show (length rs) ++ " passed")
  return (p, length rs)

--------------------------------------------------------------------------
-- Part I (taken from the examples in the specification)

checkTokTests, atomTests, stmtTests :: [Test]
checkTokTests =
  [ ("checkTok Plus [Plus,Nat 4,RBrace]", checkTok Plus [Plus,Nat 4,RBrace])
      ==> Right [Nat 4,RBrace]
  , ("checkTok Plus [Minus,Nat 4,RBrace]", checkTok Plus [Minus,Nat 4,RBrace])
      ==> Left (Unexpected (Just Minus) Plus)
  , ("checkTok Plus []", checkTok Plus []) ==> Left (Unexpected Nothing Plus)
  ]
atomTests =
  [ ("parseAtom atomToks1", parseAtom atomToks1) ==> Right ([Plus,Ident "y",RBrace],Var "x")
  , ("parseAtom atomToks2", parseAtom atomToks2) ==> Right ([Plus,Ident "y",RBrace],Val 2)
  , ("parseAtom atomToks3", parseAtom atomToks3) ==> Right ([Plus,Ident "y",RBrace],Val (-2))
  , ("parseAtom atomToks4", parseAtom atomToks4) ==> Left (ExprNotFound (Just Plus))
  ]
stmtTests =
  [ ("parseStmt asgnToks1", parseStmt asgnToks1) ==> Right ([RBrace],Asgn "x" (Val 1))
  , ("parseStmt asgnToks2", parseStmt asgnToks2) ==> Right ([],Asgn "x" (Var "y"))
  , ("parseStmt asgnToks3", parseStmt asgnToks3) ==> Left (StmtNotFound (Just (Nat 4)))
  , ("parseStmt asgnToks4", parseStmt asgnToks4) ==> Left (ExprNotFound (Just RBrace))
  , ("parseStmt asgnToks5", parseStmt asgnToks5)
      `oneOf` [ Left (Unexpected (Just Times) Eq)
              , Left (StmtNotFound (Just (Ident "x"))) ]
  ]

--------------------------------------------------------------------------
-- Part II

termTests, blockTests, parseTests :: [Test]
termTests =
  [ ("parseTerm termToks1", parseTerm termToks1) ==> Right ([RBrace],Mul (Var "x") (Val 3))
  , ("parseTerm termToks2", parseTerm termToks2) ==> Right ([],Mul (Mul (Var "x") (Var "y")) (Val 2))
  , ("parseTerm termToks3", parseTerm termToks3) ==> Left (ExprNotFound (Just Semi))
  , ("parseTerm termToks4", parseTerm termToks4) ==> Left (ExprNotFound Nothing)
  ]
blockTests =
  [ ("parseBlock blockToks1", parseBlock blockToks1) ==> Right ([],[Asgn "y" (Var "x")])
  , ("parseBlock blockToks2", parseBlock blockToks2) ==> Right ([],[Asgn "x" (Val 4),Asgn "y" (Var "x")])
  , ("parseBlock blockToks3", parseBlock blockToks3) ==> Left (ExprNotFound (Just RParen))
  , ("parseBlock blockToks4", parseBlock blockToks4)
      `oneOf` [ Left (StmtNotFound (Just (Ident "x")))
              , Left (Unexpected (Just Times) Eq) ]
  , ("parseBlock blockToks5", parseBlock blockToks5) ==> Left (StmtNotFound Nothing)
  ]
parseTests =
  [ ("parse progStr1", parse progStr1) ==> Right [Asgn "res1" (Val 0)]
  , ("parse progStr2", parse progStr2)
      ==> Right [Asgn "v1" (Val 1),Asgn "v2" (Val 2),
                 Asgn "res1" (Add (Var "v1") (Mul (Var "v2") (Val 3)))]
  , ("parse progStr3", parse progStr3) ==> Left (BadChar '?')
  , ("parse progStr4", parse progStr4) ==> Left (StmtNotFound (Just (Nat 4)))
  , ("parse progStr5", parse progStr5) ==> Left (ExprNotFound (Just LBrace))
  , ("parse progStr6", parse progStr6) ==> Left (UnparsedInput [Ident "res1",Eq,Nat 2])
  ]

--------------------------------------------------------------------------
-- Part III

parenTests, whileTests :: [Test]
parenTests =
  [ ("parseAtom parenToks1", parseAtom parenToks1) ==> Right ([],Var "x")
  , ("parseAtom parenToks2", parseAtom parenToks2) ==> Right ([],Mul (Var "x") (Var "y"))
  , ("parseExpr parenToks3", parseExpr parenToks3) ==> Right ([],Mul (Var "x") (Add (Val 2) (Var "y")))
  , ("parseExpr parenToks4", parseExpr parenToks4) ==> Left (ExprNotFound (Just RParen))
  , ("parseExpr parenToks5", parseExpr parenToks5) ==> Left (Unexpected Nothing RParen)
  ]
whileTests =
  [ ("parse fact", parse fact) ==> factParse
  , ("parse badFact1", parse badFact1) ==> Left (Unexpected (Just LParen) LBrace)
  , ("parse badFact2", parse badFact2) ==> Left (StmtNotFound (Just RBrace))
  , ("parse badFact3", parse badFact3) ==> Left (Unexpected (Just (Ident "acc")) RBrace)
  ]

main :: IO ()
main = do
  rs <- sequence
    [ section "Part I: checkTok"              checkTokTests
    , section "Part I: parseAtom"             atomTests
    , section "Part I: parseStmt"             stmtTests
    , section "Part II: parseTerm"            termTests
    , section "Part II: parseBlock"           blockTests
    , section "Part II: parse"                parseTests
    , section "Part III: bracketed parseAtom" parenTests
    , section "Part III: while loops"         whileTests
    ]
  let (p, t) = foldr (\(a, b) (c, d) -> (a + c, b + d)) (0, 0) rs
  putStrLn ("\nTOTAL: " ++ show p ++ "/" ++ show t ++ " tests passed")
  if p == t then exitSuccess else exitFailure
