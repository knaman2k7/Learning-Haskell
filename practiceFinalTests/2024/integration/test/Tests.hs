module Main where

import Control.Exception (SomeException, evaluate, try)
import Control.Monad (forM)
import System.Exit (exitFailure, exitSuccess)
import GHC.Real ((%))

import Types
import Utilities
import Examples
import Int

--------------------------------------------------------------------------
-- Tiny test harness

data Test = Test String (IO (Either String ()))

(==>) :: (Show a, Eq a) => (String, a) -> a -> Test
(name, actual) ==> expected = Test name $ do
  r <- try (evaluate (actual == expected))
  return $ case r of
    Left ex     -> Left ("exception: " ++ takeWhile (/= '\n') (show (ex :: SomeException)))
    Right True  -> Right ()
    Right False -> Left ("expected: " ++ show expected ++ "\n      got:      " ++ show actual)
infix 1 ==>

-- Polynomials are compared ignoring zero-coefficient terms
nz :: Polynomial -> Polynomial
nz = filter ((/= 0) . fst)

showInt :: Expr -> String
showInt = maybe "Fail" pretty . simplifiedInt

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
-- Tests (taken from the examples in the specification)

addPTests, mulPTests, sumProdTests, termTests, polyTests :: [Test]
addPTests =
  [ ("addP p2 p2", nz (addP p2 p2)) ==> [(2,1)]
  , ("addP p3 p4", nz (addP p3 p4)) ==> [(2,2),(1,1),(-2,0)]
  , ("addP p5 [(0,0)]", nz (addP p5 [(0,0)])) ==> p5
  ]
mulPTests =
  [ ("mulP p3 p4", nz (mulP p3 p4)) ==> [(8,3),(-18,2),(13,1),(-3,0)]
  ]
sumProdTests =
  [ ("sumP [[(0,0)]]", nz (sumP [[(0,0)]])) ==> []
  , ("sumP [p1,p2,p3,p4,p5]", nz (sumP [p1,p2,p3,p4,p5])) ==> [(2,3),(2,2),(5,0)]
  , ("prodP [p3,p5]", nz (prodP [p3,p5])) ==> [(4,5),(-6,4),(-2,3),(10,2),(-8,1),(2,0)]
  ]
termTests =
  [ ("diffT (1,0)", diffT (1,0)) ==> (0,0)
  , ("diffT (2,3)", diffT (2,3)) ==> (6,2)
  , ("intT (1,0)",  intT (1,0))  ==> (1,1)
  , ("intT (2,3)",  intT (2,3))  ==> (1 % 2,4)
  ]
polyTests =
  [ ("diffP p3", nz (diffP p3)) ==> [(4,1),(-3,0)]
  , ("intP p3",  nz (intP p3))  ==> [(2 % 3,3),((-3) % 2,2),(1,1)]
  ]

diffETests :: [Test]
diffETests =
  [ ("printDiff e3",  pretty (simplifiedDiff e3))  ==> "[4x - 3]"
  , ("printDiff e10", pretty (simplifiedDiff e10)) ==> "[24x^2 - 36x + 13]"
  , ("printDiff e11", pretty (simplifiedDiff e11)) ==> "[-1] . [x]^-2 . log[x] + [x]^-2"
  ]

intETests :: [Test]
intETests =
  [ ("intE e3",      intE e3)      ==> Just (P [(2 % 3,3),((-3) % 2,2),(1,1)])
  , ("printInt e3",  showInt e3)  ==> "[(1/6)] . [4x^3 - 9x^2 + 6x]"
  , ("printInt e6",  showInt e6)  ==> "[(1/6)] . [3x^4 + 4x^3 - 15x^2 + 18x]"
  , ("printInt e8",  showInt e8)  ==> "[x] . ([-1] + log[x])"
  , ("printInt e9",  showInt e9)  ==> "log[x]"
  , ("printInt e10", showInt e10) ==> "[(1/2)] . [4x^4 - 12x^3 + 13x^2 - 6x + 1]"
  , ("printInt e11", showInt e11) ==> "[(1/2)] . (log[x])^2"
  , ("printInt e12", showInt e12) ==> "[2x^2 - 3x + 1] . ([-1] + log[2x^2 - 3x + 1])"
  , ("printInt e13", showInt e13) ==> "[(2/5)] . ([2x^2 - 3x + 1])^(5/2)"
  , ("printInt e14", showInt e14) ==> "[(2/25)] . ([5] . [2x^2 - 3x + 1])^(5/2)"
  , ("printInt e15", showInt e15) ==> "[(1/3)] . [x^3 - 3x] . ([-1] + log[x^3 - 3x])"
  , ("printInt e16", showInt e16) ==> "Fail"
  ]

main :: IO ()
main = do
  rs <- sequence
    [ section "addP"          addPTests
    , section "mulP"          mulPTests
    , section "sumP / prodP"  sumProdTests
    , section "diffT / intT"  termTests
    , section "diffP / intP"  polyTests
    , section "diffE"         diffETests
    , section "intE"          intETests
    ]
  let (p, t) = foldr (\(a, b) (c, d) -> (a + c, b + d)) (0, 0) rs
  putStrLn ("\nTOTAL: " ++ show p ++ "/" ++ show t ++ " tests passed")
  if p == t then exitSuccess else exitFailure
